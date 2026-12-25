#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UNINSTALL=false
DRY_RUN=false
BUILD_GRAMMAR=true
TARGETS=()

if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
    C_RESET=$'\033[0m'
    C_BOLD=$'\033[1m'
    C_DIM=$'\033[2m'
    C_CYAN=$'\033[36m'
    C_GREEN=$'\033[32m'
    C_YELLOW=$'\033[33m'
    C_RED=$'\033[31m'
else
    C_RESET=""
    C_BOLD=""
    C_DIM=""
    C_CYAN=""
    C_GREEN=""
    C_YELLOW=""
    C_RED=""
fi

log_header() {
    printf '\n  %sAbyss Editors%s  %s·  %s%s\n' "${C_BOLD}" "${C_RESET}" "${C_DIM}" "$1" "${C_RESET}"
    printf '  %s────────────────────────────────────────────────%s\n' "${C_DIM}" "${C_RESET}"
}

log_step() {
    printf '  %s●%s %-9s %s\n' "${C_CYAN}" "${C_RESET}" "$1" "$2"
}

log_warn() {
    printf '  %s!%s %-9s %s\n' "${C_YELLOW}" "${C_RESET}" "$1" "$2"
}

log_err() {
    printf '  %s✗%s %-9s %s\n' "${C_RED}" "${C_RESET}" "$1" "$2" >&2
}

log_done() {
    printf '  %s────────────────────────────────────────────────%s\n' "${C_DIM}" "${C_RESET}"
    printf '  %s✓%s %s\n\n' "${C_GREEN}" "${C_RESET}" "$1"
}

usage() {
    cat <<EOF
Usage: ./install.sh [options] [editors...]

Editors:
  vscode     VS Code, VSCodium, Cursor, Windsurf (Abyss + Seal + abyssls)
  helix      Helix editor (Abyss tree-sitter + Seal + abyssls)
  neovim     Neovim (Abyss + Seal + abyssls, zero plugin manager needed)
  zed        Zed editor (dev extension for Abyss + Seal + abyssls)
  all        Install for all four editors

Options:
  -u, --uninstall         Remove installed Abyss editor integrations
  -n, --dry-run           Show what would be done without changing files
      --no-grammar-build  Skip running 'hx --grammar fetch/build' for Helix
  -h, --help              Show this help message
EOF
}

run_cmd() {
    if [[ "${DRY_RUN}" == true ]]; then
        printf '  %s  dry-run: %s%s\n' "${C_DIM}" "$*" "${C_RESET}"
        return 0
    fi
    "$@"
}

find_python() {
    if command -v python3 >/dev/null 2>&1; then
        command -v python3
    elif command -v python >/dev/null 2>&1; then
        command -v python
    else
        printf ''
    fi
}

find_abyssls() {
    if command -v abyssls >/dev/null 2>&1; then
        command -v abyssls
        return 0
    fi
    if [[ -n "${ABYSS_INSTALL_DIR:-}" && -x "${ABYSS_INSTALL_DIR}/bin/abyssls" ]]; then
        printf '%s' "${ABYSS_INSTALL_DIR}/bin/abyssls"
        return 0
    fi
    if [[ -x "${HOME}/.abyss/bin/abyssls" ]]; then
        printf '%s' "${HOME}/.abyss/bin/abyssls"
        return 0
    fi
    printf ''
}

os_name() {
    case "$(uname -s)" in
        Darwin) printf 'macos' ;;
        Linux) printf 'linux' ;;
        *) printf 'unix' ;;
    esac
}

helix_config_dir() {
    printf '%s' "${XDG_CONFIG_HOME:-${HOME}/.config}/helix"
}

nvim_config_dir() {
    printf '%s' "${XDG_CONFIG_HOME:-${HOME}/.config}/nvim"
}

zed_config_dir() {
    if [[ "$(os_name)" == "macos" ]]; then
        printf '%s' "${HOME}/Library/Application Support/Zed"
    else
        printf '%s' "${XDG_CONFIG_HOME:-${HOME}/.config}/zed"
    fi
}

detect_vscode_clis() {
    local found=()
    for cli in code codium cursor windsurf; do
        if command -v "${cli}" >/dev/null 2>&1; then
            found+=("${cli}")
        fi
    done
    printf '%s\n' "${found[@]:-}"
}

detect_targets() {
    local detected=()
    local clis
    clis="$(detect_vscode_clis)"
    if [[ -n "${clis}" || -d "${HOME}/.vscode/extensions" ]]; then
        detected+=("vscode")
    fi
    if command -v hx >/dev/null 2>&1 || [[ -d "$(helix_config_dir)" ]]; then
        detected+=("helix")
    fi
    if command -v nvim >/dev/null 2>&1 || [[ -d "$(nvim_config_dir)" ]]; then
        detected+=("neovim")
    fi
    if command -v zed >/dev/null 2>&1 || [[ -d "$(zed_config_dir)" ]]; then
        detected+=("zed")
    fi
    printf '%s\n' "${detected[@]:-}"
}

cleanup_legacy_vscode() {
    local ext_dir="${HOME}/.vscode/extensions"
    [[ -d "${ext_dir}" ]] || return 0
    for old in "${ext_dir}/abyss-lang" "${ext_dir}/abyss-seal" "${ext_dir}"/abyss.abyssls-client-*; do
        if [[ -e "${old}" ]]; then
            run_cmd rm -rf "${old}"
            log_step "VS Code" "removed legacy $(basename "${old}")"
        fi
    done
}

install_vscode() {
    local py
    py="$(find_python)"
    if [[ -z "${py}" ]]; then
        log_err "VS Code" "python3 is required to package the extension"
        return 1
    fi
    local vs_dir="${ROOT_DIR}/vscode"
    local vsix="${vs_dir}/abyss-lang.vsix"
    if [[ ! -d "${vs_dir}/node_modules" ]]; then
        if command -v npm >/dev/null 2>&1; then
            log_step "VS Code" "installing npm dependencies"
            run_cmd npm --prefix "${vs_dir}" ci --omit=dev --silent
        else
            log_warn "VS Code" "npm not found; packaging syntax highlighting without LSP client deps"
        fi
    fi
    local server
    server="$(find_abyssls)"
    if [[ "${DRY_RUN}" == true ]]; then
        log_step "VS Code" "would package ${vsix}"
    else
        "${py}" "${vs_dir}/package_vscode.py" "${vs_dir}" --output "${vsix}" --server "${server}"
    fi
    cleanup_legacy_vscode
    local installed=false
    local cli
    while IFS= read -r cli; do
        [[ -n "${cli}" ]] || continue
        if [[ "${DRY_RUN}" == true ]]; then
            log_step "VS Code" "would install ${vsix} via ${cli}"
        else
            "${cli}" --install-extension "${vsix}" --force >/dev/null
            log_step "VS Code" "installed abyss-lang 0.2.0 via ${cli}"
        fi
        installed=true
    done < <(detect_vscode_clis)
    if [[ "${installed}" == false ]]; then
        local target_dir="${HOME}/.vscode/extensions/abyss.abyss-lang-0.2.0"
        run_cmd rm -rf "${target_dir}"
        run_cmd mkdir -p "${target_dir}"
        if [[ "${DRY_RUN}" == false ]]; then
            "${py}" -c 'import sys, zipfile; z=zipfile.ZipFile(sys.argv[1]); [z.extract(n, sys.argv[2]) for n in z.namelist() if n.startswith("extension/")]' "${vsix}" "${target_dir}"
            mv "${target_dir}/extension/"* "${target_dir}/"
            rmdir "${target_dir}/extension"
        fi
        log_step "VS Code" "extracted to ${target_dir}"
    fi
}

uninstall_vscode() {
    local cli
    while IFS= read -r cli; do
        [[ -n "${cli}" ]] || continue
        for id in abyss.abyss-lang abyss.abyssls-client; do
            if [[ "${DRY_RUN}" == true ]]; then
                log_step "VS Code" "would uninstall ${id} via ${cli}"
            else
                "${cli}" --uninstall-extension "${id}" >/dev/null 2>&1 || true
            fi
        done
        log_step "VS Code" "uninstalled via ${cli}"
    done < <(detect_vscode_clis)
    cleanup_legacy_vscode
    for old in "${HOME}/.vscode/extensions"/abyss.abyss-lang-*; do
        if [[ -e "${old}" ]]; then
            run_cmd rm -rf "${old}"
        fi
    done
    if [[ -f "${ROOT_DIR}/vscode/abyss-lang.vsix" ]]; then
        run_cmd rm -f "${ROOT_DIR}/vscode/abyss-lang.vsix"
    fi
}

install_helix() {
    local py
    py="$(find_python)"
    if [[ -z "${py}" ]]; then
        log_err "Helix" "python3 is required to update languages.toml"
        return 1
    fi
    local cfg
    cfg="$(helix_config_dir)"
    local queries_dst="${cfg}/runtime/queries/abyss"
    run_cmd rm -rf "${queries_dst}"
    run_cmd mkdir -p "${queries_dst}"
    run_cmd cp "${ROOT_DIR}/helix/runtime/queries/abyss/"*.scm "${queries_dst}/"
    if [[ "${DRY_RUN}" == true ]]; then
        log_step "Helix" "would merge languages.toml into ${cfg}/languages.toml"
    else
        "${py}" "${ROOT_DIR}/scripts/merge_helix_toml.py" "${cfg}/languages.toml" --snippet "${ROOT_DIR}/helix/languages.toml"
        log_step "Helix" "updated queries and ${cfg}/languages.toml"
    fi
    if [[ "${BUILD_GRAMMAR}" == true ]] && command -v hx >/dev/null 2>&1; then
        if [[ "${DRY_RUN}" == true ]]; then
            log_step "Helix" "would run hx --grammar fetch && hx --grammar build"
        else
            if hx --grammar fetch >/dev/null 2>&1 && hx --grammar build >/dev/null 2>&1; then
                log_step "Helix" "fetched and built abyss grammar"
            else
                log_warn "Helix" "grammar build failed; run 'hx --grammar fetch && hx --grammar build' manually"
            fi
        fi
    fi
}

uninstall_helix() {
    local py
    py="$(find_python)"
    local cfg
    cfg="$(helix_config_dir)"
    if [[ -d "${cfg}/runtime/queries/abyss" ]]; then
        run_cmd rm -rf "${cfg}/runtime/queries/abyss"
    fi
    if [[ -n "${py}" && -f "${cfg}/languages.toml" ]]; then
        run_cmd "${py}" "${ROOT_DIR}/scripts/merge_helix_toml.py" "${cfg}/languages.toml" --remove
    fi
    log_step "Helix" "removed Abyss/Seal config and queries"
}

install_neovim() {
    local dst
    dst="$(nvim_config_dir)/pack/abyss/start/abyss-editors"
    run_cmd rm -rf "${dst}"
    run_cmd mkdir -p "${dst}"
    if [[ "${DRY_RUN}" == false ]]; then
        cp -R "${ROOT_DIR}/neovim/." "${dst}/"
    fi
    log_step "Neovim" "installed plugin to ${dst}"
}

uninstall_neovim() {
    local pack_dir
    pack_dir="$(nvim_config_dir)/pack/abyss"
    if [[ -d "${pack_dir}" ]]; then
        run_cmd rm -rf "${pack_dir}"
    fi
    log_step "Neovim" "removed ${pack_dir}"
}

install_zed() {
    local dst
    dst="$(zed_config_dir)/extensions/abyss-dev"
    run_cmd rm -rf "${dst}"
    run_cmd mkdir -p "${dst}"
    if [[ "${DRY_RUN}" == false ]]; then
        cp -R "${ROOT_DIR}/zed/." "${dst}/"
    fi
    log_step "Zed" "staged dev extension at ${dst}"
    printf '  %s            open Zed -> Extensions -> Install Dev Extension -> select that folder%s\n' "${C_DIM}" "${C_RESET}"
}

uninstall_zed() {
    local dst
    dst="$(zed_config_dir)/extensions/abyss-dev"
    if [[ -d "${dst}" ]]; then
        run_cmd rm -rf "${dst}"
    fi
    log_step "Zed" "removed ${dst}"
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -u|--uninstall) UNINSTALL=true ;;
        -n|--dry-run) DRY_RUN=true ;;
        --no-grammar-build) BUILD_GRAMMAR=false ;;
        -h|--help) usage; exit 0 ;;
        vscode|helix|neovim|zed) TARGETS+=("$1") ;;
        all) TARGETS=("vscode" "helix" "neovim" "zed") ;;
        *)
            log_err "cli" "unknown argument: $1"
            usage
            exit 1
            ;;
    esac
    shift
done

if [[ ${#TARGETS[@]} -eq 0 ]]; then
    while IFS= read -r target; do
        [[ -n "${target}" ]] && TARGETS+=("${target}")
    done < <(detect_targets)
fi

MODE="install"
if [[ "${UNINSTALL}" == true ]]; then
    MODE="uninstall"
elif [[ "${DRY_RUN}" == true ]]; then
    MODE="dry-run"
fi

log_header "${MODE}"

if [[ ${#TARGETS[@]} -eq 0 ]]; then
    log_warn "detect" "no supported editors found; pass vscode, helix, neovim, zed, or all"
    exit 0
fi

count=0
for target in "${TARGETS[@]}"; do
    case "${target}" in
        vscode)
            if [[ "${UNINSTALL}" == true ]]; then uninstall_vscode; else install_vscode; fi
            ;;
        helix)
            if [[ "${UNINSTALL}" == true ]]; then uninstall_helix; else install_helix; fi
            ;;
        neovim)
            if [[ "${UNINSTALL}" == true ]]; then uninstall_neovim; else install_neovim; fi
            ;;
        zed)
            if [[ "${UNINSTALL}" == true ]]; then uninstall_zed; else install_zed; fi
            ;;
    esac
    count=$((count + 1))
done

if [[ "${UNINSTALL}" == false && -z "$(find_abyssls)" ]]; then
    log_warn "abyssls" "not found in PATH or ~/.abyss/bin; syntax highlighting works, install abyss for LSP"
fi

if [[ "${UNINSTALL}" == true ]]; then
    log_done "Done (${count} editors cleaned)"
else
    log_done "Done (${count} editors configured)"
fi
