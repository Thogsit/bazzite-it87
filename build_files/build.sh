#!/bin/bash
set -ouex pipefail

# Get the exact kernel version from the installed kernel RPM
KERNEL_VERSION=$(rpm -q kernel --queryformat '%{VERSION}-%{RELEASE}.%{ARCH}')
echo "Detected kernel version: ${KERNEL_VERSION}"

# Install build dependencies
dnf5 install -y \
    gcc \
    make \
    git

# Clone the it87 repository
git clone https://github.com/frankcrawford/it87.git /tmp/it87

# Build the module
cd /tmp/it87
make TARGET="${KERNEL_VERSION}"

# Remove the in-kernel it87 module to prevent conflicts
IN_KERNEL_IT87="/usr/lib/modules/${KERNEL_VERSION}/kernel/drivers/hwmon/it87.ko"
if [ -f "${IN_KERNEL_IT87}" ]; then
    rm -f "${IN_KERNEL_IT87}"
    echo "Removed in-kernel it87 module"
elif [ -f "${IN_KERNEL_IT87}.xz" ]; then
    rm -f "${IN_KERNEL_IT87}.xz"
    echo "Removed in-kernel it87.ko.xz module"
elif [ -f "${IN_KERNEL_IT87}.zst" ]; then
    rm -f "${IN_KERNEL_IT87}.zst"
    echo "Removed in-kernel it87.ko.zst module"
fi

# Install it87 module to the updates directory (takes priority over kernel/)
install -D -m 644 it87.ko "/usr/lib/modules/${KERNEL_VERSION}/updates/it87.ko"

# Update module dependencies
depmod "${KERNEL_VERSION}"

# Clean up build artifacts
cd /
rm -rf /tmp/it87

# Create modprobe configuration for it87
cat > /etc/modprobe.d/it87.conf << 'EOF'
options it87 ignore_resource_conflict=1
EOF

# Auto-load the module at boot
echo "it87" > /etc/modules-load.d/it87.conf

