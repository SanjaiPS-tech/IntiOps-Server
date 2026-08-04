#!/usr/bin/env bash
# InitOps-Server - Multi-purpose utility server setup script for Linux
# Main entry point

set -euo pipefail

# ============================================================================
# GLOBALS & CONSTANTS
# ============================================================================

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly LIB_DIR="${SCRIPT_DIR}/lib"
readonly CONFIG_DIR="${SCRIPT_DIR}/config"
readonly STATE_DIR="${SCRIPT_DIR}/state"
readonly STATE_FILE="${STATE_DIR}/.initops-state"

readonly VERSION="1.0.0-alpha"
readonly PROJECT_NAME="InitOps-Server"

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly BOLD='\033[1m'
readonly NC='\033[0m' # No Color

# ============================================================================
# SOURCE LIBRARIES
# ============================================================================

# shellcheck source=lib/core.sh
source "${LIB_DIR}/core.sh"

# shellcheck source=lib/vpn.sh
source "${LIB_DIR}/vpn.sh"

# shellcheck source=lib/docker.sh
source "${LIB_DIR}/docker.sh"

# shellcheck source=lib/ollama.sh
source "${LIB_DIR}/ollama.sh"

# shellcheck source=lib/nginx.sh
source "${LIB_DIR}/nginx.sh"

# shellcheck source=lib/services/raspap.sh
source "${LIB_DIR}/services/raspap.sh"

# shellcheck source=lib/services/pihole.sh
source "${LIB_DIR}/services/pihole.sh"

# shellcheck source=lib/services/n8n.sh
source "${LIB_DIR}/services/n8n.sh"

# shellcheck source=lib/services/samba.sh
source "${LIB_DIR}/services/samba.sh"

# shellcheck source=lib/services/sterling-pdf.sh
source "${LIB_DIR}/services/sterling-pdf.sh"

# shellcheck source=lib/services/cockpit.sh
source "${LIB_DIR}/services/cockpit.sh"

# shellcheck source=lib/services/grafana.sh
source "${LIB_DIR}/services/grafana.sh"

# ============================================================================
# HELPER FUNCTIONS
# ============================================================================

print_banner() {
    echo -e "${CYAN}${BOLD}"
    cat << 'EOF'
    ██╗███╗   ██╗███████╗██╗  ██╗████████╗██████╗  █████╗  ██████╗ ███████╗██████╗ 
    ██║████╗  ██║██╔════╝██║  ██║╚══██╔══╝██╔══██╗██╔══██╗██╔═══██╗██╔════╝██╔══██╗
    ██║██╔██╗ ██║█████╗  ███████║   ██║   ██████╔╝███████║██║   ██║█████╗  ██████╔╝
    ██║██║╚██╗██║██╔══╝  ██╔══██║   ██║   ██╔══██╗██╔══██║██║   ██║██╔══╝  ██╔══██╗
    ██║██║ ╚████║███████╗██║  ██║   ██║   ██║  ██║██║  ██║╚██████╔╝███████╗██║  ██║
    ╚═╝╚═╝  ╚═══╝╚══════╝╚═╝  ╚═╝   ╚═╝   ╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝ ╚══════╝╚═╝  ╚═╝
EOF
    echo -e "${NC}"
    echo -e "${BOLD}${PROJECT_NAME} v${VERSION}${NC} — Multi-purpose utility server setup for Linux"
    echo
}

print_usage() {
    cat << EOF
Usage: $0 [OPTIONS]

OPTIONS:
    -h, --help                  Show this help message
    -v, --version               Show version
    -c, --config FILE           Use configuration file (YAML)
    -n, --non-interactive       Run in non-interactive mode (requires --config)
    -t, --target USER@HOST      Remote target for deployment
    --generate-config           Generate example configuration file
    --skip-os-check             Skip OS compatibility check (for dry-run from non-Debian)
    --dry-run                   Show what would be done without executing
    --reset-state               Reset installation state (use with caution)
    --module MODULE             Run only specific module (vpn|docker|ollama|nginx|raspap|pihole|n8n|samba|sterling-pdf|cockpit|grafana)

EXAMPLES:
    # Interactive setup (recommended for first run)
    sudo ./initops.sh

    # Non-interactive with config file
    ./initops.sh --generate-config > config.yaml
    # Edit config.yaml, then:
    sudo ./initops.sh --config config.yaml --non-interactive

    # Remote deployment
    sudo ./initops.sh --target user@192.168.1.100

    # Dry run from non-Debian host (e.g., Arch Linux)
    ./initops.sh --skip-os-check --dry-run --config config.yaml

    # Run only VPN module
    sudo ./initops.sh --module vpn

EOF
}

# ============================================================================
# CONFIGURATION HANDLING
# ============================================================================

declare -A CONFIG=(
    [vpn_provider]="pangolin"
    [ollama_enabled]="true"
    [ollama_model]="auto"
    [ollama_gpu]="true"
    [raspap_enabled]="true"
    [pihole_enabled]="true"
    [n8n_enabled]="true"
    [samba_enabled]="true"
    [sterling_pdf_enabled]="true"
    [cockpit_enabled]="true"
    [grafana_enabled]="true"
    [nginx_domain]="local"
    [nginx_ssl]="self-signed"
    [nginx_auth_provider]="basic"
    [network_interface]="eth0"
    [ap_interface]="wlan0"
)

parse_args() {
    local non_interactive=false
    local generate_config=false
    local skip_os_check=false
    local dry_run=false
    local reset_state=false
    local target=""
    local config_file=""
    local single_module=""

    while [[ $# -gt 0 ]]; do
        case $1 in
            -h|--help)
                print_usage
                exit 0
                ;;
            -v|--version)
                echo "${PROJECT_NAME} v${VERSION}"
                exit 0
                ;;
            -c|--config)
                config_file="$2"
                shift 2
                ;;
            -n|--non-interactive)
                non_interactive=true
                shift
                ;;
            -t|--target)
                target="$2"
                shift 2
                ;;
            --generate-config)
                generate_config=true
                shift
                ;;
            --skip-os-check)
                skip_os_check=true
                shift
                ;;
            --dry-run)
                dry_run=true
                shift
                ;;
            --reset-state)
                reset_state=true
                shift
                ;;
            --module)
                single_module="$2"
                shift 2
                ;;
            *)
                log_error "Unknown option: $1"
                print_usage
                exit 1
                ;;
        esac
    done

    # Export for use in other functions
    export NON_INTERACTIVE="${non_interactive}"
    export GENERATE_CONFIG="${generate_config}"
    export SKIP_OS_CHECK="${skip_os_check}"
    export DRY_RUN="${dry_run}"
    export RESET_STATE="${reset_state}"
    export TARGET="${target}"
    export CONFIG_FILE="${config_file}"
    export SINGLE_MODULE="${single_module}"
}

load_config_file() {
    if [[ -n "${CONFIG_FILE}" && -f "${CONFIG_FILE}" ]]; then
        log_info "Loading configuration from ${CONFIG_FILE}"
        # Simple YAML parsing for key: value pairs
        while IFS=':' read -r key value; do
            key=$(echo "$key" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')
            value=$(echo "$value" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//; s/^"//; s/"$//; s/^'"'"'//; s/'"'"'$//')
            if [[ -n "$key" && "$key" != \#* ]]; then
                CONFIG["$key"]="$value"
            fi
        done < <(grep -E '^[[:space:]]*[a-z_]+:' "${CONFIG_FILE}" | sed 's/^[[:space:]]*//')
    fi
}

generate_config_template() {
    cat << 'EOF'
# InitOps-Server Configuration
# Generate with: ./initops.sh --generate-config > config.yaml

vpn:
  provider: "pangolin"          # pangolin | tailscale | both | none

ollama:
  enabled: true
  model: "auto"                 # auto | specific model name (e.g., llama3.1:8b)
  gpu_acceleration: true        # Use GPU if available

services:
  raspap: true
  pihole: true
  n8n: true
  samba: true
  sterling_pdf: true
  cockpit: true
  grafana: true

nginx:
  domain: "local"               # local | your.domain.com
  ssl: "self-signed"            # self-signed | letsencrypt | none
  auth:
    provider: "basic"           # basic | oidc | authelia
    users:
      - "admin:hashed_password"

network:
  interface: "eth0"             # Primary interface
  ap_interface: "wlan0"         # For RaspAP (wireless interfaces)
EOF
}

# ============================================================================
# MAIN INSTALLATION FLOW
# ============================================================================

run_module() {
    local module="$1"
    case "$module" in
        vpn)
            install_vpn "${CONFIG[vpn_provider]}"
            ;;
        docker)
            install_docker
            ;;
        ollama)
            install_ollama "${CONFIG[ollama_model]}" "${CONFIG[ollama_gpu]}"
            ;;
        nginx)
            setup_nginx
            ;;
        raspap)
            install_raspap "${CONFIG[network_interface]}" "${CONFIG[ap_interface]}"
            ;;
        pihole)
            install_pihole
            ;;
        n8n)
            install_n8n
            ;;
        samba)
            install_samba
            ;;
        sterling-pdf)
            install_sterling_pdf
            ;;
        cockpit)
            install_cockpit
            ;;
        grafana)
            install_grafana
            ;;
        *)
            log_error "Unknown module: $module"
            return 1
            ;;
    esac
}

run_full_installation() {
    log_info "Starting full installation..."

    # Core setup
    log_step "1/11" "Updating system packages"
    update_system

    log_step "2/11" "Installing base dependencies"
    install_base_deps

    # VPN
    log_step "3/11" "Setting up VPN (${CONFIG[vpn_provider]})"
    install_vpn "${CONFIG[vpn_provider]}"

    # Docker
    log_step "4/11" "Installing Docker"
    install_docker

    # Ollama
    if [[ "${CONFIG[ollama_enabled]}" == "true" ]]; then
        log_step "5/11" "Deploying Ollama with hardware-aware model selection"
        install_ollama "${CONFIG[ollama_model]}" "${CONFIG[ollama_gpu]}"
    else
        log_step "5/11" "Skipping Ollama (disabled in config)" ""
    fi

    # nginx
    log_step "6/11" "Configuring nginx reverse proxy"
    setup_nginx

    # Services
    local service_num=7
    if [[ "${CONFIG[raspap_enabled]}" == "true" ]]; then
        log_step "${service_num}/11" "Installing RaspAP"
        install_raspap "${CONFIG[network_interface]}" "${CONFIG[ap_interface]}"
        ((service_num++))
    fi

    if [[ "${CONFIG[pihole_enabled]}" == "true" ]]; then
        log_step "${service_num}/11" "Installing Pi-hole"
        install_pihole
        ((service_num++))
    fi

    if [[ "${CONFIG[n8n_enabled]}" == "true" ]]; then
        log_step "${service_num}/11" "Installing n8n"
        install_n8n
        ((service_num++))
    fi

    if [[ "${CONFIG[samba_enabled]}" == "true" ]]; then
        log_step "${service_num}/11" "Installing Samba"
        install_samba
        ((service_num++))
    fi

    if [[ "${CONFIG[sterling_pdf_enabled]}" == "true" ]]; then
        log_step "${service_num}/11" "Installing Sterling PDF"
        install_sterling_pdf
        ((service_num++))
    fi

    if [[ "${CONFIG[cockpit_enabled]}" == "true" ]]; then
        log_step "${service_num}/11" "Installing Cockpit"
        install_cockpit
        ((service_num++))
    fi

    if [[ "${CONFIG[grafana_enabled]}" == "true" ]]; then
        log_step "${service_num}/11" "Installing Grafana"
        install_grafana
        ((service_num++))
    fi

    log_success "Installation complete!"
    print_summary
}

print_summary() {
    echo
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════════════════${NC}"
    echo -e "${BOLD}                    INSTALLATION SUMMARY${NC}"
    echo -e "${CYAN}${BOLD}═══════════════════════════════════════════════════════════════${NC}"
    echo
    echo -e "${GREEN}✓${NC} System updated and base dependencies installed"
    echo -e "${GREEN}✓${NC} VPN: ${CONFIG[vpn_provider]}"
    echo -e "${GREEN}✓${NC} Docker installed"
    [[ "${CONFIG[ollama_enabled]}" == "true" ]] && echo -e "${GREEN}✓${NC} Ollama deployed (model: ${CONFIG[ollama_model]})"
    echo -e "${GREEN}✓${NC} nginx reverse proxy configured"
    [[ "${CONFIG[raspap_enabled]}" == "true" ]] && echo -e "${GREEN}✓${NC} RaspAP installed"
    [[ "${CONFIG[pihole_enabled]}" == "true" ]] && echo -e "${GREEN}✓${NC} Pi-hole installed"
    [[ "${CONFIG[n8n_enabled]}" == "true" ]] && echo -e "${GREEN}✓${NC} n8n installed"
    [[ "${CONFIG[samba_enabled]}" == "true" ]] && echo -e "${GREEN}✓${NC} Samba installed"
    [[ "${CONFIG[sterling_pdf_enabled]}" == "true" ]] && echo -e "${GREEN}✓${NC} Sterling PDF installed"
    [[ "${CONFIG[cockpit_enabled]}" == "true" ]] && echo -e "${GREEN}✓${NC} Cockpit installed"
    [[ "${CONFIG[grafana_enabled]}" == "true" ]] && echo -e "${GREEN}✓${NC} Grafana installed"
    echo
    echo -e "${BOLD}Next Steps:${NC}"
    echo -e "  • Access dashboard at: ${CYAN}https://$(hostname -I | awk '{print $1}')${NC}"
    echo -e "  • Cockpit: ${CYAN}https://$(hostname -I | awk '{print $1}'):9090${NC}"
    echo -e "  • Grafana: ${CYAN}http://$(hostname -I | awk '{print $1}'):3000${NC}"
    [[ "${CONFIG[n8n_enabled]}" == "true" ]] && echo -e "  • n8n: ${CYAN}http://$(hostname -I | awk '{print $1}'):5678${NC}"
    [[ "${CONFIG[pihole_enabled]}" == "true" ]] && echo -e "  • Pi-hole: ${CYAN}http://$(hostname -I | awk '{print $1}'):8080/admin${NC}"
    echo
}

# ============================================================================
# ENTRY POINT
# ============================================================================

main() {
    # Ensure we're root for actual installation (not dry-run or generate-config)
    if [[ "${DRY_RUN}" != "true" && "${GENERATE_CONFIG}" != "true" && $EUID -ne 0 ]]; then
        log_error "This script must be run as root (use sudo)"
        exit 1
    fi

    # Initialize state directory
    mkdir -p "${STATE_DIR}"

    # Handle reset state
    if [[ "${RESET_STATE}" == "true" ]]; then
        log_warn "Resetting installation state..."
        rm -f "${STATE_FILE}"
        log_success "State reset complete"
    fi

    # Handle generate config
    if [[ "${GENERATE_CONFIG}" == "true" ]]; then
        generate_config_template
        exit 0
    fi

    # Load config file if provided
    load_config_file

    print_banner

    if [[ "${DRY_RUN}" == "true" ]]; then
        log_warn "DRY RUN MODE - No changes will be made"
    fi

    # OS check
    if [[ "${SKIP_OS_CHECK}" != "true" ]]; then
        check_os_compatibility
    else
        log_warn "Skipping OS compatibility check (--skip-os-check)"
    fi

    # Single module or full installation
    if [[ -n "${SINGLE_MODULE}" ]]; then
        log_info "Running single module: ${SINGLE_MODULE}"
        run_module "${SINGLE_MODULE}"
    else
        run_full_installation
    fi
}

# Run main if not sourced
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    parse_args "$@"
    main
fi