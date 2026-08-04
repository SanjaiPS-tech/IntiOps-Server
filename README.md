# InitOps-Server

> **Multi-purpose utility server setup script for Linux** — Automates bootstrapping, provisioning, and environment initialization for Raspberry Pi, Debian, Arch, Ubuntu, and other Linux distributions.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Shell: Bash](https://img.shields.io/badge/Shell-Bash-green.svg)]
[![Platform: Linux](https://img.shields.io/badge/Platform-Linux-blue.svg)]

---

## 🎯 Overview

InitOps-Server is an interactive, modular setup script that transforms a fresh Linux installation into a production-ready utility server. Designed for **Raspberry Pi**, **Debian**, **Arch**, **Ubuntu**, and compatible distributions, it provides:

- **Modular VPN support** — Pangolin, Tailscale, both, or none
- **Hardware-aware LLM deployment** — Ollama with automatic model selection based on system resources
- **Idempotent design** — Safe to re-run; tracks state to avoid duplicate operations
- **Cross-platform** — Run from any host (including non-Debian/Arch) with `--skip-os-check` for dry-runs
- **Single sign-on** — Unified authentication across all services via nginx reverse proxy

---

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        InitOps-Server                            │
├─────────────────────────────────────────────────────────────────┤
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐          │
│  │   Frontend   │  │  Middleware  │  │   Backend    │          │
│  ├──────────────┤  ├──────────────┤  ├──────────────┤          │
│  │ • Dashboard  │  │ • nginx      │  │ • Cockpit    │          │
│  │ • Drag-drop  │  │   (reverse   │  │ • Grafana    │          │
│  │   UI         │  │   proxy)     │  │ • Docker     │          │
│  │ • Single Auth│  │ • Auth       │  │   Services   │          │
│  └──────────────┘  └──────────────┘  └──────────────┘          │
└─────────────────────────────────────────────────────────────────┘
```

---

## 🚀 Features

### Core Services

| Service | Description | Deployment |
|---------|-------------|------------|
| **RaspAP** | Wireless access point management | Native |
| **Pi-hole** | Network-wide ad blocking | Docker |
| **n8n** | Workflow automation platform | Docker |
| **Ollama** | Local LLM inference (hardware-aware) | Docker |
| **Firewall** | UFW/iptables managed via RaspAP | Native |

### Management & Monitoring

| Component | Purpose |
|-----------|---------|
| **Cockpit** | System administration web UI |
| **Grafana** | Metrics visualization & dashboards |
| **nginx** | Reverse proxy + single auth gateway |
| **Docker** | Container orchestration for services |

---

## 📋 Requirements

### Hardware (Minimum)
- **CPU**: 2+ cores (ARM64 or x86_64)
- **RAM**: 2 GB (4 GB+ recommended for Ollama)
- **Storage**: 16 GB+ free space
- **Network**: Ethernet recommended for server duty

### Software
- **OS**: Raspberry Pi OS, Debian 12/13, Ubuntu 22.04/24.04, Arch Linux
- **Privileges**: `sudo` access required
- **Tools**: `curl`, `git`, `bash` (pre-installed on most distros)

---

## 🛠️ Installation

### Quick Start (Interactive)

```bash
# Clone the repository
git clone https://github.com/SanjaiPS-tech/IntiOps-Server.git
cd IntiOps-Server

# Make executable and run
chmod +x initops.sh
sudo ./initops.sh
```

### Dry Run from Any Host (Arch, Fedora, etc.)

```bash
# Test configuration without making changes
./initops.sh --skip-os-check --dry-run
```

### Non-Interactive (Automated)

```bash
# With predefined config (generates config.yaml first)
./initops.sh --config config.yaml --non-interactive
```

---

## ⚙️ Configuration

### VPN Options

| Option | Description |
|--------|-------------|
| `pangolin` | Pangolin VPN (no account required) |
| `tailscale` | Tailscale mesh VPN |
| `both` | Both Pangolin and Tailscale |
| `none` | No VPN (local network only) |

### Ollama Model Selection

The script automatically selects models based on available RAM:

| RAM | Default Model |
|-----|---------------|
| < 4 GB | `tinyllama:1.1b` |
| 4–8 GB | `llama3.2:3b` |
| 8–16 GB | `llama3.1:8b` |
| 16–32 GB | `llama3.1:8b` + `codellama:7b` |
| 32 GB+ | `llama3.1:70b` (quantized) |

Override with `--model <model-name>`.

---

## 🔐 Single Sign-On (SSO)

All services are accessible through a unified nginx reverse proxy with:

- **Single authentication** — One login for Dashboard, Cockpit, Grafana, n8n, Pi-hole
- **Role-based access** — Admin / Operator / Viewer roles
- **TLS termination** — Automatic Let's Encrypt or self-signed certs
- **Drag-and-drop dashboard** — Rearrange service widgets visually

---

## 📁 Project Structure

```
InitOps-Server/
├── initops.sh              # Main entry point
├── lib/
│   ├── core.sh             # Core utilities (logging, state, OS detection)
│   ├── vpn.sh              # VPN module (Pangolin/Tailscale)
│   ├── docker.sh           # Docker + compose management
│   ├── ollama.sh           # Ollama hardware-aware deployment
│   ├── nginx.sh            # Reverse proxy + auth
│   └── services/           # Individual service modules
│       ├── raspap.sh
│       ├── pihole.sh
│       ├── n8n.sh
│       ├── cockpit.sh
│       └── grafana.sh
├── config/
│   ├── default.yaml        # Default configuration
│   └── examples/           # Example configs
├── state/
│   └── .initops-state      # Idempotency tracking (auto-generated)
└── tests/
    └── bats/               # BATS integration tests
```

---

## 🧪 Testing

```bash
# Run unit tests
bats tests/bats/

# Test specific module
bats tests/bats/vpn.bats
```

---

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit changes (`git commit -m 'Add amazing feature'`)
4. Push to branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

### Development Guidelines

- **Idempotency first** — Every operation must be safely re-runnable
- **State tracking** — Use `lib/core.sh` state functions
- **Modular design** — Each service in `lib/services/`
- **Shellcheck clean** — `shellcheck lib/*.sh lib/services/*.sh`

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

---

## 📞 Support

- **Issues**: [GitHub Issues](https://github.com/SanjaiPS-tech/IntiOps-Server/issues)
- **Discussions**: [GitHub Discussions](https://github.com/SanjaiPS-tech/IntiOps-Server/discussions)

---

<div align="center">
  <strong>Built for homelabs, edge deployments, and self-hosted enthusiasts</strong>
</div>