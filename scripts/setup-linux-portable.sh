#!/usr/bin/env bash
set -euo pipefail

script_directory="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/setup-host-common.sh
source "$script_directory/lib/setup-host-common.sh"
# shellcheck source=scripts/lib/setup-portable.sh
source "$script_directory/lib/setup-portable.sh"

usage() {
  cat <<'EOF'
Usage: scripts/setup-linux-portable.sh [--location DIR] [HOST_NAME]

Sets up Home Manager on a shared Linux server without root, using nix-portable.
Creates hosts/HOST_NAME from template/linux-portable unless it already exists.
If HOST_NAME is omitted, the script prompts for it.

  --location DIR  keep the Nix store in DIR/.nix-portable (default: home
                  directory, or the location used by the previous run)
EOF
}

location=""
host_name_argument=""
while (($# > 0)); do
  case "$1" in
    -h | --help)
      usage
      exit 0
      ;;
    --location)
      (($# >= 2)) || setup_die "--location requires a directory"
      location="$2"
      shift
      ;;
    --*)
      setup_die "unknown option: $1"
      ;;
    *)
      [[ -z "$host_name_argument" ]] || setup_die "host name specified more than once"
      host_name_argument="$1"
      ;;
  esac
  shift
done

setup_require_linux
[[ ! -e /etc/NIXOS && ! -e /run/current-system/nixos-version ]] \
  || setup_die "use scripts/setup-nixos.sh on NixOS"
[[ -z "${DOTNIX_PORTABLE:-}" ]] \
  || setup_die "run this script from plain Bash: start a session with DOTNIX_KEEP_BASH=1"

repo_root="$(setup_repo_root)"
host_name="$(setup_host_name "$host_name_argument")"
user_name="$(setup_user_name)"
home_directory="$(setup_user_home "$user_name")"
nix_system="$(setup_nix_system)"

data_directory="$home_directory/.local/share/dotnix-portable"
nix_portable="$data_directory/nix-portable"
launcher="$home_directory/.local/bin/dotnix-portable"

mkdir -p "$data_directory"
if [[ -z "$location" && -r "$data_directory/location" ]]; then
  location="$(< "$data_directory/location")"
fi
location="${location:-$home_directory}"
mkdir -p "$location"
location="$(cd "$location" && pwd -P)"
# nix-portable expands its paths unquoted.
[[ "$location" != *[[:space:]]* ]] || setup_die "the location must not contain spaces: $location"
printf '%s\n' "$location" > "$data_directory/location"
export NP_LOCATION="$location"

portable_install "$nix_portable" "$nix_system"
if [[ -z "${NP_RUNTIME:-}" ]]; then
  NP_RUNTIME="$(portable_runtime "$nix_portable" "$location")" \
    || setup_die "nix-portable does not work on this server"
fi
export NP_RUNTIME
setup_log "nix-portable runtime: $NP_RUNTIME"
[[ "$NP_RUNTIME" != proot ]] \
  || setup_log "user namespaces are not available; file access will be slower"
setup_create_host \
  "$repo_root" "linux-portable" "$host_name" "$user_name" "$home_directory" "$nix_system"
portable_home_manager_switch "$nix_portable" "$repo_root" "$host_name"

portable_write_launcher "$launcher" "$nix_portable" "$location" "$NP_RUNTIME"
"$launcher" fish --no-config -c true \
  || setup_die "Fish does not start through nix-portable; the Bash startup files were left unchanged"
portable_configure_bash "$home_directory" "$launcher"
setup_log "setup completed for $host_name; log in again to use Fish"
