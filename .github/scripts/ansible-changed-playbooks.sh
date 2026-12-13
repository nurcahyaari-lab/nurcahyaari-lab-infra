#!/usr/bin/env bash
# Prints the playbooks affected by the changes between two commits, one per line,
# in the same order as playbooks/site.yaml. Run it from the ansible/ directory:
#
#   ../.github/scripts/ansible-changed-playbooks.sh <base-sha> <head-sha>
#
# A line is either "<playbook>" (run on all its hosts) or "<playbook>@<host>,<host>"
# (run only on those hosts, with --limit).
#
# How a changed file maps to playbooks:
#   playbooks/<name>.yaml        -> that playbook
#   playbooks/site.yaml          -> the playbooks it newly imports
#                                     (anything besides imports/names/comments changed -> everything)
#   roles/<role>/...             -> every playbook that lists the role
#   inventory/group_vars/<group> -> every playbook whose hosts include that group (or all)
#   inventory/host_vars/<host>   -> the playbooks for that host's groups, limited to that host
#                                     + the playbooks in hostvars_readers, on all their hosts
#   inventory/hosts.ini          -> only the host lines that changed:
#                                     the playbooks for that host's groups, limited to that host
#                                     + common.yaml on all hosts if a host or IP was added/removed
#                                       (every machine's /etc/hosts lists the others)
#                                     a [group:vars] or [group:children] change -> everything
#   *.md                         -> nothing
#   anything else                -> site.yaml (ansible.cfg, requirements, ...)
#
# Playbooks in never_limit always run on all their hosts, because one host needs
# something another host makes during the run.
#
# Prints site.yaml if the commits can't be compared (first push, force-push).
# Prints nothing if no ansible files changed.
set -euo pipefail

base=$1
head=$2

# k8s_cluster.yaml: a worker joins with the token the control plane creates in the same run.
never_limit="k8s_cluster.yaml"

# Playbooks that read other hosts' host_vars through hostvars, so they don't run on the host
# whose file changed. Any host_vars change runs them.
# k8s_node_setting.yaml: runs on the control plane and taints each node from its host_vars.
hostvars_readers="k8s_node_setting.yaml"

everything() {
  echo site.yaml
  exit 0
}

if [[ $base =~ ^0+$ ]] || ! changed=$(git diff --name-only --relative "$base" "$head" 2>/dev/null); then
  everything
fi

# One line per wanted run: "<playbook><TAB><limit>". An empty limit means all hosts.
# Set limit=... in front of a call to add to limit those playbooks.
want=""
limit=""
add() {
  local p
  for p in "$@"; do
    p=${p#playbooks/}
    [[ $p == site.yaml ]] && continue
    if [[ " $never_limit " == *" $p "* ]]; then
      want+="$p"$'\t\n'
    else
      want+="$p"$'\t'"$limit"$'\n'
    fi
  done
}

# Word boundary that works in both GNU and BSD grep -E.
b_start='(^|[^[:alnum:]_-])'
b_end='([^[:alnum:]_-]|$)'

# The playbooks whose "hosts:" line mentions any of these groups.
playbooks_for_groups() {
  local groups
  groups=$(IFS='|'; echo "$*")
  grep -lE "^[[:space:]]*hosts:.*${b_start}(${groups})${b_end}" playbooks/*.yaml || true
}

# The host lines of hosts.ini at a commit, as "<group><TAB><host><TAB><ansible_host><TAB><line>".
inventory_entries() {
  git show "$1:./inventory/hosts.ini" 2>/dev/null | awk '
    /^[[:space:]]*([#;]|$)/ { next }
    /^\[/ { group = $0; gsub(/^\[|\].*$/, "", group); next }
    {
      ip = ""
      for (i = 2; i <= NF; i++) if ($i ~ /^ansible_host=/) ip = substr($i, 14)
      print group "\t" $1 "\t" ip "\t" $0
    }' || true
}

# The playbooks site.yaml imports at a commit, one per line.
site_imports() {
  git show "$1:./playbooks/site.yaml" 2>/dev/null |
    sed -nE 's/.*import_playbook:[[:space:]]*([^[:space:]#]+).*/\1/p' || true
}

# site.yaml at a commit without comments, blank lines, play names and imports.
site_rest() {
  git show "$1:./playbooks/site.yaml" 2>/dev/null |
    grep -vE '^[[:space:]]*(#|$|-?[[:space:]]*name:|-?[[:space:]]*(ansible\.builtin\.)?import_playbook:)' || true
}

while IFS= read -r f; do
  [[ -z $f ]] && continue
  case $f in
    playbooks/site.yaml)
      # Only imports added/removed (and comments/names): run just the newly imported playbooks.
      # Anything else changed in it -> everything.
      [[ $(site_rest "$base") != $(site_rest "$head") ]] && everything
      # shellcheck disable=SC2046
      add $(comm -13 <(site_imports "$base" | sort -u) <(site_imports "$head" | sort -u))
      ;;
    playbooks/*.yaml)
      add "$f"
      ;;
    roles/*)
      role=${f#roles/}
      role=${role%%/*}
      # shellcheck disable=SC2046
      add $(grep -lE "^[[:space:]]*-[[:space:]]*${role}[[:space:]]*$" playbooks/*.yaml || true)
      ;;
    inventory/group_vars/*)
      group=${f#inventory/group_vars/}
      group=${group%%/*}
      group=${group%.yaml}
      group=${group%.yml}
      [[ $group == all ]] && everything
      # shellcheck disable=SC2046
      add $(playbooks_for_groups "$group" all)
      ;;
    inventory/host_vars/*)
      host=${f#inventory/host_vars/}
      host=${host%%/*}
      host=${host%.yaml}
      host=${host%.yml}
      # The groups the host is in, from hosts.ini at the new commit.
      host_groups=$(inventory_entries "$head" | awk -F'\t' -v h="$host" '$2 == h { print $1 }' | sort -u)
      # shellcheck disable=SC2046,SC2086
      limit=$host add $(playbooks_for_groups $host_groups all)
      # shellcheck disable=SC2086
      add $hostvars_readers
      ;;
    inventory/hosts.ini)
      old=$(inventory_entries "$base" | sort)
      new=$(inventory_entries "$head" | sort)
      added=$(comm -13 <(printf '%s\n' "$old") <(printf '%s\n' "$new") | awk NF)
      removed=$(comm -23 <(printf '%s\n' "$old") <(printf '%s\n' "$new") | awk NF)

      # Only comments or blank lines changed
      [[ -z $added$removed ]] && continue

      # [group:vars] and [group:children] can change any host, so don't guess
      printf '%s\n%s\n' "$added" "$removed" | cut -f1 | grep -q : && everything

      # A host or an IP was added or removed: /etc/hosts on every machine needs it
      if [[ $(cut -f2,3 <<<"$old" | sort -u) != $(cut -f2,3 <<<"$new" | sort -u) ]]; then
        add playbooks/common.yaml
      fi

      # Run the playbooks of each new or changed host line, only on those hosts.
      # Lines that were only removed have no host left to run on.
      [[ -z $added ]] && continue
      hosts=$(cut -f2 <<<"$added" | awk '!seen[$0]++' | paste -sd, -)
      # shellcheck disable=SC2046
      limit=$hosts add $(playbooks_for_groups $(cut -f1 <<<"$added" | sort -u) all)
      ;;
    *.md)
      ;;
    *)
      everything
      ;;
  esac
done <<<"$changed"

[[ -z $want ]] && exit 0

# Print in site.yaml order, then any playbook that isn't imported by site.yaml.
# A playbook wanted on all hosts and on some hosts runs on all hosts.
ordered=$(sed -nE 's/.*import_playbook:[[:space:]]*([^[:space:]]+).*/\1/p' playbooks/site.yaml)
names=$(cut -f1 <<<"$want" | awk 'NF && !seen[$0]++')
{
  printf '%s\n' "$ordered" | grep -xF -f <(printf '%s\n' "$names") || true
  printf '%s\n' "$names" | grep -vxF -f <(printf '%s\n' "$ordered") || true
} | awk 'NF && !seen[$0]++' | while IFS= read -r book; do
  # Check for an all-hosts entry in awk: $(...) would drop a trailing empty limit.
  if awk -F'\t' -v b="$book" '$1 == b && $2 == "" { f = 1 } END { exit !f }' <<<"$want"; then
    echo "$book"
  else
    limits=$(awk -F'\t' -v b="$book" '$1 == b { print $2 }' <<<"$want")
    echo "$book@$(tr ',' '\n' <<<"$limits" | awk 'NF && !seen[$0]++' | paste -sd, -)"
  fi
done
