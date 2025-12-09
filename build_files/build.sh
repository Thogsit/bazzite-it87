#!/bin/bash
set -ouex pipefail

### Build the it87 kernel module

# Get the exact kernel version from the installed kernel RPM
KERNEL_VERSION=$(rpm -q kernel --queryformat '%{VERSION}-%{RELEASE}.%{ARCH}')
echo "Detected kernel version: ${KERNEL_VERSION}"

# Extract the bazzite kernel release tag (e.g., "6.12.8-ba15" from "6.12.8-ba15.fc42.x86_64")
KERNEL_TAG=$(echo "${KERNEL_VERSION}" | sed 's/\.fc[0-9]*\..*$//')
echo "Kernel tag: ${KERNEL_TAG}"

# Download kernel-devel RPM from bazzite-org/kernel-bazzite GitHub releases
KERNEL_DEVEL_URL="https://github.com/bazzite-org/kernel-bazzite/releases/download/${KERNEL_TAG}/kernel-devel-${KERNEL_VERSION}.rpm"

echo "Downloading kernel-devel from: ${KERNEL_DEVEL_URL}"
curl -L -o /tmp/kernel-devel.rpm "${KERNEL_DEVEL_URL}"

# Install kernel-devel
dnf5 install -y /tmp/kernel-devel.rpm

# Install build dependencies
dnf5 install -y \
    gcc \
    make \
    git

# Clone the it87 repository
git clone https://github.com/frankcrawford/it87.git /tmp/it87

# Build the module
cd /tmp/it87

# The Makefile uses TARGET to determine the kernel version (defaults to uname -r)
# We override it to build for our target kernel
make TARGET="${KERNEL_VERSION}"

# Install the module to the correct location
install -D -m 644 it87.ko "/usr/lib/modules/${KERNEL_VERSION}/extra/it87.ko"

# Update module dependencies
depmod -a "${KERNEL_VERSION}"

# Clean up build artifacts
cd /
rm -rf /tmp/it87 /tmp/kernel-devel.rpm

# Create modprobe configuration for it87
# The ignore_resource_conflict option is often needed because ACPI claims these resources
cat > /etc/modprobe.d/it87.conf << 'EOF'
options it87 ignore_resource_conflict=1
EOF

# Auto-load the module at boot
echo "it87" > /etc/modules-load.d/it87.conf

#### Example for enabling a System Unit File
systemctl enable podman.socket

