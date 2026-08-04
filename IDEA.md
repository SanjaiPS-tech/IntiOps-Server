# InitOps-Server — Project Specification

> **Vision**: A modular, cross-platform setup script that transforms any Linux machine (Pi, Debian, Arch, Ubuntu, mini PCs) into a production-ready utility server with unified dashboard, SSO, and self-hosted services.

---

## 🎯 Core Concept

**InitOps-Server** automates bootstrapping, provisioning, and environment initialization for:

- **Raspberry Pi** (3/4/5, Zero 2W)
- **Debian** 12/13 (Bookworm/Trixie) — *primary deployment target*
- **Ubuntu** 22.04/24.04 LTS
- **Arch Linux** / CachyOS (build host support via `--skip-os-check`)
- **x86_64 mini PCs** (Beelink, Minisforum, Protectli, etc.)

### Key Principles

| Principle | Implementation |
|-----------|----------------|
| **Modular** | Each service independent; enable/disable via config |
| **Idempotent** | Safe to re-run; state tracking prevents duplicate operations |
| **Cross-platform** | Run from any Linux host; dry-run mode for validation |
| **Hardware-aware** | Auto-detects resources (RAM, GPU, arch) for optimal defaults |
| **Single Sign-On** | Unified auth via nginx reverse proxy across all services |
| **Privacy-first** | No-account VPN options (Pangolin), local-first AI (Ollama) |
| **Edge-ready** | Works on ARM SBCs, headless, with WiFi AP fallback |

---

## 🏗️ Architecture (Three-Layer)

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

| Layer | Components | Responsibility |
|-------|------------|----------------|
| **Frontend** | Dashboard, Drag-and-drop UI, Auth Portal | User-facing unified interface |
| **Middleware** | nginx (reverse proxy + auth), SSL/TLS termination | Traffic routing, authentication, cert management |
| **Backend** | Cockpit, Grafana, Docker services (Pi-hole, n8n, Ollama, etc.) | System admin, monitoring, containerized workloads |

### Data Flow

```
User → [Browser] → nginx (TLS + Auth) → Service Backends
                    ↓
              [Dashboard UI] ←→ [Service Widgets] ←→ [Individual UIs]
```

---

## 🚀 Core Features (v3 Scope)

### Services Managed

| Service | Type | Description | Deployment | Config Key |
|---------|------|-------------|------------|------------|
| **RaspAP** | Network | Wireless AP management + firewall (UFW/iptables) | Native | `services.raspap` |
| **Pi-hole** | Network | DNS-level ad blocking & filtering | Docker | `services.pihole` |
| **n8n** | Automation | Workflow automation (user + system tasks) | Docker | `services.n8n` |
| **Ollama** | AI | Local LLM inference with hardware-aware model selection | Docker | `ollama.enabled` |
| **Firewall** | Security | UFW/iptables managed via RaspAP integration | Native | `services.raspap` |

### Management & Monitoring

| Component | Purpose | Access |
|-----------|---------|--------|
| **Cockpit** | System administration (logs, services, storage, accounts) | Dashboard / Direct |
| **Grafana** | Metrics visualization, dashboards, alerting | Dashboard / Direct |
| **nginx** | Reverse proxy, SSO gateway, TLS termination | All services |
| **Docker** | Container orchestration for all Dockerized services | CLI / Dashboard |

### Authentication & Access

- **Single Sign-On** — One login for Dashboard, Cockpit, Grafana, n8n, Pi-hole
- **Role-based access** — Admin / Operator / Viewer (planned)
- **TLS termination** — Let's Encrypt (public) or self-signed (local)
- **Auth providers** — Basic auth (default), OIDC, Authelia (planned)

---

## ⚙️ Configuration Design

### VPN Options (Modular, Mutually Exclusive)

| Provider | Mode | Account Required | Best For |
|----------|------|------------------|----------|
| **Pangolin** | Mesh/Relay | No | Privacy-first, no signup |
| **Tailscale** | Mesh | Yes (free tier) | Easy device sharing, MagicDNS |
| **Both** | Dual | Mixed | Redundancy, flexibility |
| **None** | Local only | N/A | Air-gapped, isolated |

```yaml
vpn:
  provider: "pangolin"   # pangolin | tailscale | both | none
```

### Ollama Hardware-Aware Model Selection

| System RAM | Default Model | Quantization | Use Case |
|------------|---------------|--------------|----------|
| < 4 GB | `tinyllama:1.1b` | Q4_K_M | Basic chat, testing |
| 4–8 GB | `llama3.2:3b` | Q4_K_M | General purpose |
| 8–16 GB | `llama3.1:8b` | Q4_K_M | Balanced quality/speed |
| 16–32 GB | `llama3.1:8b` + `codellama:7b` | Q4_K_M | Code + chat |
| 32 GB+ | `llama3.1:70b` | Q4_K_M / Q5_K_M | High quality |

> GPU acceleration (AMD Radeon/ROCm, NVIDIA/CUDA) auto-detected and enabled.

```yaml
ollama:
  enabled: true
  model: "auto"              # auto | specific model name
  gpu_acceleration: true     # Use GPU if available
```

### Complete Configuration File (`config.yaml`)

```yaml
# InitOps-Server v3 Configuration
vpn:
  provider: "pangolin"           # pangolin | tailscale | both | none
  
ollama:
  enabled: true
  model: "auto"                  # auto | specific model name
  gpu_acceleration: true         # Use GPU if available (Radeon/AMD)

services:
  raspap: true
  pihole: true
  n8n: true
  cockpit: true
  grafana: true

nginx:
  domain: "local"                # local | your.domain.com
  ssl: "self-signed"             # self-signed | letsencrypt | none
  auth:
    provider: "basic"            # basic | oidc | authelia
    users:
      - "admin:hashed_password"

network:
  interface: "eth0"              # Primary interface
  ap_interface: "wlan0"          # For RaspAP (Pi only)
```

Generated via: `./initops.sh --generate-config`

---

## 🛠️ Installation Modes

| Mode | Command | Use Case |
|------|---------|----------|
| **Interactive** | `sudo ./initops.sh` | First-time setup, guided configuration |
| **Dry-run** | `./initops.sh --skip-os-check --dry-run` | Preview changes, validate config |
| **Non-interactive** | `./initops.sh --config config.yaml --non-interactive` | Automation, CI/CD, re-deploys |
| **Remote** | `./initops.sh --target user@host` | Headless Pi, edge devices |
| **Cross-platform** | `./initops.sh --skip-os-check` | Run from Arch/macOS to Debian target |

---

## 📁 Project Structure (Planned)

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
└── docs/                      # Documentation
    ├── architecture.md
    ├── vpn-setup.md
    └── troubleshooting.md
```

---

## 🔧 Technical Requirements

### Hardware (Minimum → Recommended)

| Resource | Minimum | Recommended | Notes |
|----------|---------|-------------|-------|
| **CPU** | 2+ cores (ARM64/x86_64) | 4+ cores | Pi 4/5, x86_64 mini PCs |
| **RAM** | 2 GB | 8 GB+ | 4 GB+ for Ollama |
| **Storage** | 16 GB free | 64 GB+ | SSD/NVMe preferred |
| **Network** | Ethernet | 1 Gbps | WiFi for AP mode only |

### Software Dependencies

| Requirement | Versions |
|-------------|----------|
| **OS** | Raspberry Pi OS, Debian 12/13, Ubuntu 22.04/24.04, Arch |
| **Privileges** | `sudo` required |
| **Tools** | `curl`, `git`, `bash` (pre-installed) |
| **Remote Host** | Any Linux (with `--skip-os-check`) |

---

## 🎯 Design Decisions & Rationale

| Decision | Rationale | Trade-off |
|----------|-----------|-----------|
| **Bash + BATS** | Universal on Linux; no runtime dependencies | Limited data structures; mitigated with helper libs |
| **State file (`.initops-state`)** | Simple idempotency without external DB | File-based; not distributed (single-node v3) |
| **nginx for SSO** | Mature, performant, supports OIDC/Authhelia | More complex than Traefik/Caddy; chosen for Debian compatibility |
| **Docker for services** | Isolation, easy updates, compose orchestration | Overhead on Pi Zero; native alternatives documented |
| **Pangolin as default VPN** | No account required; aligns with privacy-first | Smaller community than Tailscale; both offered |
| **Debian 13 primary target** | Stable, long-term support, Raspberry Pi OS base | Newer packages may need backports; documented |

---

## 🗺️ Roadmap

### v3.0 (Current — Alpha)

- [x] Core: OS detection, state management, idempotency framework
- [ ] VPN: Pangolin, Tailscale, both, none modules
- [ ] Docker: Compose management, service templates
- [ ] Ollama: Hardware detection, auto model selection
- [ ] nginx: Reverse proxy, SSL, basic auth
- [ ] Services: RaspAP, Pi-hole, n8n, Cockpit, Grafana
- [ ] Dashboard: Unified UI, drag-drop, SSO portal
- [ ] Testing: BATS suite, CI pipeline
- [ ] Docs: User guide, API reference

### v3.1 — Platform Expansion & Polish
- Ubuntu Core / Snap support (immutable OS)
- Fedora / RHEL / AlmaLinux support
- ARM SBC matrix (Pi 3/4/5, Orange Pi, Radxa, Banana Pi)
- x86_64 mini PC profiles (Beelink, Minisforum, Protectli)
- Unattended install ISO (custom Debian installer)

### v3.2 — Service Ecosystem Growth
- Home Assistant (Docker + supervisor)
- Portainer (container management UI)
- Uptime Kuma (uptime monitoring)
- AdGuard Home (DoH/DoT DNS filtering)
- Paperless-ngx (document management + OCR)
- Immich (photo/video backup + AI tagging)
- Vaultwarden (Bitwarden-compatible password manager)
- Nextcloud (file sync, contacts, calendar, Collabora)

### v3.3 — AI & Intelligence Layer
- Local RAG pipeline (Ollama + ChromaDB + ingestion)
- n8n AI nodes (pre-built LLM workflows)
- System health AI (log analysis, anomaly detection)
- Voice interface (Whisper STT + Piper TTS)
- Model marketplace (curated GGUF one-click deploy)

### v3.4 — Networking & Edge
- WireGuard mesh (native config alongside VPN options)
- mDNS/DNS-SD (Avahi zero-config service discovery)
- Taildrop / file sharing (secure mesh file transfer)
- Split DNS (internal/external views)
- 4G/LTE failover (ModemManager WAN redundancy)

### v3.5 — Enterprise & Multi-Node
- Ansible collection (fleet deployment)
- Cluster mode (multi-node shared config/state)
- Centralized logging (Loki + Promtail)
- Backup/restore (Restic/Borg → S3/Backblaze)
- Policy engine (OPA/Gatekeeper compliance as code)

### Platform & Developer Experience
- TUI installer (`dialog`/`whiptail` — no GUI needed)
- Web-based installer (headless first-boot config)
- Plugin SDK (third-party service modules)
- Telemetry (opt-in anonymous usage stats)
- VS Code devcontainer (one-click dev environment)

---

## 🧪 Testing Strategy

- **Unit**: BATS tests per module (`tests/bats/*.bats`)
- **Integration**: Full deploy on Pi 4, Pi 5, x86_64 VM
- **Lint**: `shellcheck` on all `.sh` files (CI gate)
- **Idempotency**: Re-run test suite on configured systems
- **Cross-platform**: Test `--skip-os-check` from Arch → Debian VM

---

## 🤝 Contributing Guidelines

1. Fork → feature branch (`feature/amazing-feature`)
2. Follow **idempotency first** — every operation re-runnable
3. Use `lib/core.sh` state functions (`state_set`, `state_get`, `state_check`)
4. Modular design — new services in `lib/services/`
5. Shellcheck clean — `shellcheck lib/*.sh lib/services/*.sh`
6. Test-driven — add BATS tests for new features
7. PR against `v3-alpha` branch

---

## 📄 License

MIT License — see [LICENSE](LICENSE)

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

> **Status**: v3-alpha • Active development on `v3-alpha` branch • Deploy target: Debian 13 (Trixie) • Cross-platform from Arch/CachyOS