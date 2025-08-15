# Prometheus Labs: Complete Monitoring Mastery

A comprehensive, hands-on course for learning Prometheus, Grafana, and monitoring best practices from beginner to production-ready deployment.

## Course Overview

This course takes you on a complete journey through modern monitoring infrastructure. Starting from basic concepts, you'll build a production-ready monitoring stack with security, performance optimization, and operational best practices.

**What you'll build:**
```
[Your Server] → [Node Exporter] → [Prometheus] → [Grafana] → [Production Monitoring]
     ↓              ↓                ↓            ↓             ↓
  System Metrics  Collection    Time Series   Visualization  Alerting & Ops
```

**Learning approach:**
- **Hands-on practice** - Build everything from scratch
- **Progressive complexity** - From basics to production
- **Real-world scenarios** - Practical exercises and problems
- **Copy-paste friendly** - All commands ready to execute
- **Production ready** - Security, performance, and operations

## Learning Objectives

By completing this course, you will:

**Technical Skills:**
- Install and configure Prometheus, Node Exporter, and Grafana natively
- Master PromQL (Prometheus Query Language) for metrics analysis
- Build custom dashboards and implement alerting strategies
- Monitor applications with custom metrics and instrumentation
- Troubleshoot common monitoring infrastructure issues

**Operational Excellence:**
- Implement production-grade security (authentication, TLS, firewall)
- Optimize performance for scale and efficiency
- Design backup and disaster recovery procedures
- Establish monitoring best practices and operational procedures

**Real-world Experience:**
- Debug monitoring stack issues systematically
- Make informed architecture decisions (native vs containerized)
- Plan monitoring strategies for production environments
- Understand monitoring observability principles

## Course Structure

### Foundation Phase

**[01. Getting Started](01-getting-started.md)** *(~15 minutes)*
- Course introduction and learning objectives
- Architecture overview and component relationships
- Environment setup and prerequisites verification
- SSH connection and basic server preparation

**[02. Basic Installation](02-basic-installation.md)** *(~20 minutes)*
- Native Prometheus installation with systemd
- Node Exporter setup for system metrics
- Service configuration and basic security
- Verification and initial data collection

**[03. Grafana Setup](03-grafana-setup.md)** *(~15 minutes)*
- Grafana installation and configuration
- Prometheus data source integration
- Popular dashboard imports and customization
- Basic navigation and interface overview

### Learning Phase

**[04. First Queries](04-first-queries.md)** *(~25 minutes)*
- PromQL fundamentals and syntax
- Essential system metrics exploration
- Rate calculations and aggregation functions
- Time series concepts and query optimization

**[05. Hands-on Exercises](05-hands-on-exercises.md)** *(~60 minutes)*
- Custom application monitoring with Flask
- Alerting rules implementation and testing
- Advanced dashboard creation and customization
- Log-based metrics with mtail integration
- Multi-service monitoring simulation

### Operations Phase

**[06. Troubleshooting](06-troubleshooting.md)** *(~40 minutes)*
- Systematic diagnostic methodologies
- Common problems and step-by-step solutions
- Advanced debugging techniques and tools
- Preventive measures and health monitoring

**[07. Production Ready](07-production-ready.md)** *(~90 minutes)*
- Comprehensive security hardening
- Performance optimization and scaling
- Backup and disaster recovery implementation
- Operational procedures and change management

**[08. Quick Reference](08-quick-reference.md)** *(Reference)*
- Essential commands and troubleshooting tips
- Complete PromQL reference with examples
- Security checklists and operational guides
- Emergency procedures and best practices

## Getting Started

### Prerequisites

**Infrastructure:**
- Ubuntu 22.04 server (DigitalOcean droplet via Terraform)
- Minimum 4GB RAM, 2+ CPU cores
- SSH access with private key authentication
- Firewall configured for monitoring ports

**Knowledge:**
- Basic Linux command line familiarity
- Understanding of systemd services
- Basic networking concepts (ports, HTTP)
- Optional: Python basics (for exercises)

### Quick Start

1. **Clone or access this repository**
2. **Start with**: [Getting Started Guide](01-getting-started.md)
3. **Follow the sequence**: Each guide builds on the previous
4. **Take your time**: Hands-on learning requires practice
5. **Experiment**: Try variations and explore beyond the guides

### Alternative Learning Paths

**Fast Track (Core Concepts Only):**
```
01-getting-started → 02-basic-installation → 03-grafana-setup → 04-first-queries
```

**Practical Focus (Skip Theory):**
```
02-basic-installation → 03-grafana-setup → 05-hands-on-exercises → 06-troubleshooting
```

**Production Deployment:**
```
All sections in sequence (recommended for production use)
```

## Technology Stack

### Core Components

| Component | Version | Purpose |
|-----------|---------|---------|
| **Prometheus** | Latest | Time-series database and monitoring system |
| **Node Exporter** | Latest | System metrics exporter |
| **Grafana** | Latest | Visualization and dashboarding |
| **Ubuntu** | 22.04 LTS | Operating system |
| **systemd** | System default | Service management |

### Supporting Tools

- **PromQL** - Prometheus Query Language
- **mtail** - Log-to-metrics processor
- **nginx** - Reverse proxy (optional)
- **UFW** - Firewall management
- **Python/Flask** - Custom application examples

### Why Native Installation?

This course uses native installation instead of Docker because:

- **Better Learning**: See how components actually work  
- **Production Reality**: How most enterprises deploy monitoring  
- **Debugging Skills**: Direct access to logs and configuration  
- **Performance**: Lower overhead and better resource utilization  
- **Operations**: Real-world system administration experience  

## Course Metrics

**Content Statistics:**
- **Total Time**: ~4-5 hours hands-on learning
- **Guides**: 8 comprehensive sections
- **Commands**: 200+ copy-paste ready examples
- **Queries**: 50+ PromQL examples and patterns
- **Exercises**: 5 practical scenarios with solutions

**Difficulty Progression:**
```
Beginner    Intermediate    Advanced      Expert
   ↓             ↓            ↓             ↓
Getting     Basic Install  Hands-on    Production
Started  →  Grafana Setup  Exercises  →  Ready
           First Queries   Troubleshooting
```

## Learning Outcomes Assessment

### Beginner Level (Sections 1-3)
After completing the foundation, you should be able to:
- [ ] Install and configure basic monitoring stack
- [ ] Access Prometheus and Grafana web interfaces
- [ ] Import and view pre-built dashboards
- [ ] Understand the data flow between components

### Intermediate Level (Sections 4-5)
After the learning phase, you should be able to:
- [ ] Write effective PromQL queries for system monitoring
- [ ] Create custom dashboards with appropriate visualizations
- [ ] Implement basic alerting rules and conditions
- [ ] Monitor custom applications with instrumentation

### Advanced Level (Sections 6-7)
After the operations phase, you should be able to:
- [ ] Diagnose and fix common monitoring infrastructure issues
- [ ] Implement production-grade security and performance optimization
- [ ] Design backup and disaster recovery procedures
- [ ] Establish operational procedures and change management

### Expert Level (Section 8 + Beyond)
After mastering the content, you should be able to:
- [ ] Design monitoring strategies for complex environments
- [ ] Make architectural decisions about monitoring infrastructure
- [ ] Mentor others in monitoring best practices
- [ ] Contribute to monitoring projects and communities

## Architecture Decisions

### Native vs Containerized

This course chooses native installation for educational value:

| Decision Factor | Native Choice | Alternative |
|----------------|---------------|-------------|
| **Learning Depth** | See all components | Abstracted by containers |
| **Debugging** | Direct system access | Container complexity |
| **Performance** | No container overhead | Additional layers |
| **Production Reality** | Common enterprise pattern | Varies by organization |
| **Operational Skills** | Linux system administration | Container orchestration |

### Security Model

Security is integrated throughout, not added later:

**Progressive Security:**
1. **Basic**: User isolation, file permissions
2. **Intermediate**: Authentication, firewall rules
3. **Advanced**: TLS/HTTPS, reverse proxy
4. **Production**: Comprehensive hardening

**Security-First Principles:**
- Default deny policies
- Least privilege access
- Defense in depth
- Regular security updates

## Additional Resources

### Official Documentation
- [Prometheus Documentation](https://prometheus.io/docs/)
- [Grafana Documentation](https://grafana.com/docs/)
- [PromQL Guide](https://prometheus.io/docs/prometheus/latest/querying/basics/)

### Community Resources
- [Awesome Prometheus](https://github.com/roaldnefs/awesome-prometheus)
- [Grafana Dashboard Library](https://grafana.com/grafana/dashboards/)
- [PromQL Examples](https://github.com/infinityworks/prometheus-example-queries)

### Advanced Learning
- [Prometheus Operator](https://github.com/prometheus-operator/prometheus-operator)
- [Thanos](https://thanos.io/) - Long-term storage and HA
- [Cortex](https://cortexproject.io/) - Multi-tenant Prometheus
- [OpenTelemetry](https://opentelemetry.io/) - Modern observability

## Contributing and Feedback

### How to Contribute
- **Found an issue?** Open an issue with detailed steps to reproduce
- **Have improvements?** Submit pull requests with clear descriptions
- **Want new content?** Suggest additional exercises or topics
- **Documentation fixes?** Typos and clarity improvements welcome

### Security Guidelines for Contributors

**CRITICAL: Never commit sensitive information!**

Before contributing, ensure you:
- **Remove all API tokens, keys, and passwords** from code and documentation
- **Use placeholder values** like `your-token-here` or `REPLACE_WITH_YOUR_TOKEN`
- **Check .gitignore coverage** for sensitive file patterns
- **Review diffs carefully** before committing
- **Use example/dummy data** instead of real credentials

**Common sensitive data to avoid:**
- DigitalOcean tokens (`dop_v1_...`)
- SSH private keys or key paths
- IP addresses and server details
- Default passwords and credentials
- Personal file paths (`/Users/yourname/...`)

**If you accidentally commit sensitive data:**
1. Remove the sensitive content immediately
2. Use `git filter-branch` or BFG Repo-Cleaner to remove from history
3. Rotate any exposed credentials immediately
4. Consider the exposed credentials compromised

### Course Philosophy
This course maintains focus on:
- **Practical learning** over theoretical concepts
- **Production readiness** over quick demos
- **Deep understanding** over surface coverage
- **Real-world skills** over certification preparation
- **Security awareness** throughout the learning process

## Troubleshooting Common Issues

### Before You Start
- Ensure your server meets minimum requirements (4GB RAM, 2+ cores)
- Verify SSH connectivity with private key
- Check that necessary ports are open in firewall
- Confirm you have root or sudo access

### During the Course
- 🔍 **Commands not working?** Check syntax and file paths carefully
- 🔍 **Services failing?** Review logs with `journalctl -u service-name -f`
- 🔍 **Can't access web interfaces?** Verify ports and firewall rules
- 🔍 **Configuration errors?** Use `promtool check config` for validation

### Getting Help
1. **Check the troubleshooting guide**: [Section 6](06-troubleshooting.md)
2. **Use the quick reference**: [Section 8](08-quick-reference.md)
3. **Review recent logs**: Look for error messages
4. **Verify basics**: Service status, network connectivity, file permissions

## Course Completion

### Final Project Checklist
- [ ] Complete monitoring stack installed and secured
- [ ] Custom dashboards created and functional
- [ ] Alerting rules implemented and tested
- [ ] Backup and recovery procedures established
- [ ] Production hardening applied
- [ ] Operational documentation created

### What's Next?
After completing this course, consider:
- **Advanced Topics**: Explore federation, remote storage, custom exporters
- **Certification**: Pursue Prometheus Certified Associate (PCA)
- **Real Projects**: Apply skills to actual production environments
- **Community**: Contribute to monitoring projects and help others learn
- **Specialization**: Focus on specific areas like security, performance, or scale

---

## Start Your Monitoring Journey

Ready to become a monitoring expert? Begin with the foundation:

**[Start with Getting Started →](01-getting-started.md)**

---

*This course is designed to provide practical, hands-on experience with modern monitoring infrastructure. Each section builds upon the previous, creating a comprehensive learning experience that prepares you for real-world monitoring challenges.*

**Course Repository**: [teaching-prometheus](.)  
**Course Duration**: 4-5 hours hands-on  
**Skill Level**: Beginner to Advanced  
**Prerequisites**: Basic Linux knowledge  
**Outcome**: Production-ready monitoring expertise