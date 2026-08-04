# InitOps-Server

> **Multi-purpose utility server setup script for Linux** — Automates bootstrapping, provisioning, and environment initialization for Raspberry Pi, Debian, Arch, Ubuntu, and other Linux distributions.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Shell: Bash](https://img.shields.io/badge/Shell-Bash-green.svg)]
[![Platform: Linux](https://img.shields.io/badge/Platform-Linux-blue.svg)]
[![Version: v3-alpha](https://img.shields.io/badge/Version-v3--alpha-orange.svg)]
[![Status: Active Development](https://img.shields.io/badge/Status-Active%20Development-brightgreen.svg)]

---

## 🎯 Overview

**InitOps-Server** (formerly *Pi Server Setup v3*) is an interactive, modular setup script that transforms a fresh Linux installation into a production-ready utility server. Designed for **Raspberry Pi**, **Debian**, **Arch**, **Ubuntu**, and compatible distributions, it provides:

- **Modular VPN support** — Pangolin, Tailscale, both, or none
- **Hardware-aware LLM deployment** — Ollama with automatic model selection based on system resources
- **Idempotent design** — Safe to re-run; tracks state to avoid duplicate operations
- **Cross-platform execution** — Run from any host (including non-Debian/Arch like CachyOS) with `--skip-os-check` for dry-runs
- **Single sign-on** — Unified authentication across all services via nginx reverse proxy
- **Debian 13 (Trixie) ready** — Primary deployment target with backward compatibility

> **Project Status**: v3-alpha — Active development on `v3-alpha` branch. Core modules functional; dashboard UI and SSO integration in progress.

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        InitOps-Server                            │
├─────────────────────────────────────────────────────────────────┤
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────┐  │
│  │     Frontend     │  │    Middleware    │  │   Backend    │  │
│  ├──────────────────┤  ├──────────────────┤  ├──────────────┤  │
│  │ • Unified Dash.  │  │ • nginx          │  │ • Cockpit    │  │
│  │ • Drag-drop UI   │  │   (reverse proxy)│  │ • Grafana    │  │
│  │ • Single Auth    │  │ • Auth Gateway   │  │ • Docker     │  │
│  │ • Service Widgets│  │ • TLS/SSL        │  │   Services   │  │
│  └──────────────────┘  └──────────────────┘  └──────────────┘  │
└─────────────────────────────────────────────────────────────────┘
```

### Component Mapping (from IDEA.md)

| Layer | Components | Purpose |
|-------|------------|---------|
| **Frontend** | Common Dashboard, Drag-and-drop UI, Single Auth Portal | User-facing unified interface |
| **Middleware** | nginx (reverse proxy + auth), SSL/TLS termination | Traffic routing & authentication |
| **Backend** | Debian Cockpit, Grafana, Docker services | System admin, monitoring, containers |

---

## 🚀 Features

### Core Services

| Service | Description | Deployment | Status |
|---------|-------------|------------|--------|
| **RaspAP** | Wireless access point management + firewall | Native | ✅ Planned |
| **Pi-hole** | Network-wide ad blocking & DNS filtering | Docker | ✅ Planned |
| **n8n** | Workflow automation for user & system tasks | Docker | ✅ Planned |
| **Ollama** | Local LLM inference (hardware-aware model select) | Docker | ✅ Planned |
| **Firewall** | UFW/iptables managed via RaspAP integration | Native | ✅ Planned |

### Management & Monitoring

| Component | Purpose | Access Via |
|-----------|---------|------------|
| **Cockpit** | System administration web UI | Dashboard / Direct |
| **Grafana** | Metrics visualization & dashboards | Dashboard / Direct |
| **nginx** | Reverse proxy + single auth gateway | All services |
| **Docker** | Container orchestration for services | CLI / Dashboard |

---

## 📋 Requirements

### Hardware (Minimum)

| Resource | Minimum | Recommended | Notes |
|----------|---------|-------------|-------|
| **CPU** | 2+ cores (ARM64/x86_64) | 4+ cores | Pi 4/5, x86_64 mini PCs |
| **RAM** | 2 GB | 8 GB+ | 4 GB+ for Ollama |
| **Storage** | 16 GB free | 64 GB+ | SSD/NVMe preferred |
| **Network** | Ethernet | 1 Gbps | WiFi for AP mode only |

### Software

| Requirement | Versions Supported |
|-------------|-------------------|
| **OS** | Raspberry Pi OS (Bookworm), Debian 12/13, Ubuntu 22.04/24.04, Arch Linux |
| **Privileges** | `sudo` access required |
| **Tools** | `curl`, `git`, `bash` (pre-installed on most distros) |
| **Remote Host** | Any Linux (with `--skip-os-check`) |

---

## 🛠️ Installation

### Quick Start (Interactive — On Target Machine)

```bash
# Clone the repository
git clone https://github.com/SanjaiPS-tech/IntiOps-Server.git
cd IntiOps-Server

# Switch to development branch
git checkout v3-alpha

# Make executable and run
chmod +x initops.sh
sudo ./initops.sh
```

### Dry Run from Any Host (Arch, Fedora, CachyOS, etc.)

```bash
# Test configuration without making changes on target
# Run from your workstation pointing to remote target
./initops.sh --skip-os-check --dry-run --target user@hostname
```

### Non-Interactive (Automated / CI)

```bash
# Generate config template first
./initops.sh --generate-config > config.yaml

# Edit config.yaml with your settings, then:
./initops.sh --config config.yaml --non-interactive
```

### Installation Modes Comparison

| Mode | Use Case | Flags |
|------|----------|-------|
| **Interactive** | First-time setup, exploration | (default) |
| **Dry-run** | Preview changes, validate config | `--dry-run` |
| **Non-interactive** | Automation, CI/CD, re-deploys | `--config file --non-interactive` |
| **Remote** | Headless Pi, edge devices | `--target user@host` |
| **Cross-platform** | Run from Arch/macOS to Debian target | `--skip-os-check` |

---

## ⚙️ Configuration

### VPN Options

| Option | Description | Best For |
|--------|-------------|----------|
| `pangolin` | Pangolin VPN (no account required) | Privacy-first, no signup |
| `tailscale` | Tailscale mesh VPN | Easy mesh, device sharing |
| `both` | Both Pangolin and Tailscale | Redundancy, flexibility |
| `none` | No VPN (local network only) | Air-gapped, local-only |

### Ollama Model Selection (Auto)

The script automatically selects models based on available RAM:

| RAM | Default Model(s) | Use Case |
|-----|------------------|----------|
| < 4 GB | `tinyllama:1.1b` | Basic chat, testing |
| 4–8 GB | `llama3.2:3b` | General purpose |
| 8–16 GB | `llama3.1:8b` | Balanced quality/speed |
| 16–32 GB | `llama3.1:8b` + `codellama:7b` | Code + chat |
| 32 GB+ | `llama3.1:70b` (quantized) | High quality |

**Override**: `--model <model-name>` or set in `config.yaml`.

### Configuration File Example (`config.yaml`)

```yaml
# InitOps-Server v3 Configuration
vpn:
  provider: "pangolin"          # pangolin | tailscale | both | none
  
ollama:
  enabled: true
  model: "auto"                 # auto | specific model name
  gpu_acceleration: true        # Use GPU if available (Radeon/AMD)

services:
  raspap: true
  pihole: true
  n8n: true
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
  ap_interface: "wlan0"         # For RaspAP (Pi only)
```

Generate with: `./initops.sh --generate-config`

---

## 🔐 Single Sign-On (SSO)

All services accessible through unified nginx reverse proxy:

- **Single authentication** — One login for Dashboard, Cockpit, Grafana, n8n, Pi-hole
- **Role-based access** — Admin / Operator / Viewer roles (planned)
- **TLS termination** — Automatic Let's Encrypt or self-signed certs
- **Drag-and-drop dashboard** — Rearrange service widgets visually (planned)
- **Auth providers** — Basic auth (default), OIDC, Authelia (planned)

---

## 📁 Project Structure

```
InitOps-Server/
├── initops.sh                 # Main entry point
├── lib/
│   ├── core.sh                # Core utilities (logging, state, OS detection)
│   ├── vpn.sh                 # VPN module (Pangolin/Tailscale)
│   ├── docker.sh              # Docker + compose management
│   ├── ollama.sh              # Ollama hardware-aware deployment
│   ├── nginx.sh               # Reverse proxy + auth
│   └── services/              # Individual service modules
│       ├── raspap.sh
│       ├── pihole.sh
│       ├── n8n.sh
│       ├── cockpit.sh
│       └── grafana.sh
├── config/
│   ├── default.yaml           # Default configuration
│   └── examples/              # Example configs (pi.yaml, server.yaml, minimal.yaml)
├── state/
│   └── .initops-state         # Idempotency tracking (auto-generated)
├── tests/
│   └── bats/                  # BATS integration tests
└── docs/                      # Additional documentation
    ├── architecture.md
    ├── vpn-setup.md
    └── troubleshooting.md
```

---

## 🧪 Testing

```bash
# Run all tests
bats tests/bats/

# Test specific module
bats tests/bats/vpn.bats
bats tests/bats/docker.bats

# Lint shell scripts
shellcheck lib/*.sh lib/services/*.sh initops.sh
```

---

## 🗺️ Roadmap (v3-alpha → v3-stable)

| Phase | Focus | Status |
|-------|-------|--------|
| **Core** | OS detection, state management, idempotency | ✅ Done |
| **VPN** | Pangolin, Tailscale, both, none | 🔄 In Progress |
| **Docker** | Compose management, service templates | 🔄 In Progress |
| **Ollama** | Hardware detection, model selection | 🔄 In Progress |
| **nginx** | Reverse proxy, SSL, basic auth | ⏳ Planned |
| **Services** | RaspAP, Pi-hole, n8n, Cockpit, Grafana | ⏳ Planned |
| **Dashboard** | Unified UI, drag-drop, SSO portal | ⏳ Planned |
| **Testing** | BATS suite, CI pipeline | ⏳ Planned |
| **Docs** | User guide, API reference | ⏳ Planned |

---

## 🔮 Future Enhancements

### v3.1 — Platform Expansion & Polish
- [ ] **Ubuntu Core / Snap support** — Immutable OS deployment option
- [ ] **Fedora / RHEL / AlmaLinux support** — Expand beyond Debian family
- [ ] **ARM SBC matrix** — Tested configs for Pi 3/4/5, Orange Pi, Radxa, Banana Pi
- [ ] **x86_64 mini PC profiles** — Beelink, Minisforum, Protectli optimized configs
- [ ] **Unattended install ISO** — Custom Debian installer with InitOps pre-seeded

### v3.2 — Service Ecosystem Growth
- [ ] **Home Assistant** — Docker deployment with supervisor integration
- [ ] **Portainer** — Container management UI alongside Cockpit
- [ ] **Uptime Kuma** — Service uptime monitoring dashboard
- [ ] **AdGuard Home** — Alternative to Pi-hole with DoH/DoT support
- [ ] **Paperless-ngx** — Document management & OCR pipeline
- [ ] **Immich** — Self-hosted photo/video backup with AI tagging
- [ ] **Vaultwarden** — Bitwarden-compatible password manager
- [ ] **Nextcloud** — File sync, contacts, calendar, Collabora Office

### v3.3 — AI & Intelligence Layer
- [ ] **Local RAG pipeline** — Ollama + ChromaDB + custom document ingestion
- [ ] **n8n AI nodes** — Pre-built workflows for LLM-powered automation
- [ ] **System health AI** — Log analysis, anomaly detection via local LLM
- [ ] **Voice interface** — Whisper + Piper TTS for hands-free dashboard control
- [ ] **Model marketplace** — Curated GGUF models with one-click deploy

### v3.4 — Networking & Edge
- [ ] **WireGuard mesh** — Native WireGuard config alongside VPN options
- [ ] **mDNS/DNS-SD** — Service discovery via Avahi for zero-config access
- [ ] **Taildrop / file sharing** — Secure file transfer between mesh nodes
- [ ] **Split DNS** — Internal/external DNS views for hybrid deployments
- [ ] **4G/LTE failover** — ModemManager integration for WAN redundancy

### v3.5 — Enterprise & Multi-Node
- [ ] **Ansible collection** — Deploy InitOps to fleets via Ansible
- [ ] **Cluster mode** — Multiple nodes with shared config/state
- [ ] **Centralized logging** — Loki + Promtail integration
- [ ] **Backup/restore** — Restic/Borg automated backups to S3/Backblaze
- [ ] **Policy engine** — OPA/Gatekeeper for compliance as code

### Platform & Developer Experience
- [ ] **TUI installer** — `dialog`/`whiptail` based interactive installer (no GUI needed)
- [ ] **Web-based installer** — Boot into web UI for headless first-boot config
- [ ] **Plugin SDK** — Third-party service modules via simple shell interface
- [ ] **Telemetry (opt-in)** — Anonymous usage stats to guide priorities
- [ ] **VS Code devcontainer** — One-click development environment

---

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request against `v3-alpha`

### Development Guidelines

- **Idempotency first** — Every operation must be safely re-runnable
- **State tracking** — Use `lib/core.sh` state functions (`state_set`, `state_get`, `state_check`)
- **Modular design** — Each service in `lib/services/`
- **Shellcheck clean** — `shellcheck lib/*.sh lib/services/*.sh`
- **Test-driven** — Add BATS tests for new features

---

## 📄 License

MIT License — see [LICENSE](LICENSE) for details.

---

## 🙏 Acknowledgments

- [RaspAP](https://raspap.com/) — Wireless AP management
- [Pi-hole](https://pi-hole.net/) — Network-wide ad blocking
- [n8n](https://n8n.io/) — Workflow automation
- [Ollama](https://ollama.ai/) — Local LLM inference
- [Cockpit](https://cockpit-project.org/) — Server admin UI
- [Grafana](https://grafana.com/) — Observability platform
- [Pangolin](https://pangolin.com/) — No-account VPN
- [Tailscale](https://tailscale.com/) — Mesh VPN

---

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/SanjaiPS-tech/IntiOps-Server/issues)
- **Discussions**: [GitHub Discussions](https://github.com/SanjaiPS-tech/IntiOps-Server/discussions)
- **Wiki**: [Project Wiki](https://github.com/SanjaiPS-tech/IntiOps-Server/wiki) (coming soon)

---

<div align="center">
  <strong>Built for homelabs, edge deployments, and self-hosted enthusiasts</strong><br>
  <sub>Deploy target: Debian 13 (Trixie) • Cross-platform from Arch/CachyOS • v3-alpha branch</sub>
</div>