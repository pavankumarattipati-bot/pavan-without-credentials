
#!/bin/bash
set -euxo pipefail

# ==========================================
# EC2 USER DATA - AUTOMATIC EKS SETUP
# ==========================================

AWS_REGION="ap-southeast-2"
EKS_CLUSTER_NAME="dev-cluster"
LOG_FILE="/var/log/eks-setup.log"

# Save all output to log file
exec > >(tee -a "$LOG_FILE") 2>&1

echo "=========================================="
echo "Starting EC2 automatic EKS setup"
echo "=========================================="

# Update packages
dnf update -y
dnf install -y unzip curl-minimal

# Add required PATH
export PATH="/usr/local/bin:/usr/bin:/bin:$PATH"

# ==========================================
# STEP 1: INSTALL AWS CLI
# ==========================================

echo "Installing AWS CLI..."

if ! command -v aws >/dev/null 2>&1; then

    ARCH=$(uname -m)

    if [ "$ARCH" = "x86_64" ]; then
        AWS_CLI_ARCH="x86_64"
    elif [ "$ARCH" = "aarch64" ]; then
        AWS_CLI_ARCH="aarch64"
    else
        echo "Unsupported architecture: $ARCH"
        exit 1
    fi

    cd /tmp

    curl -fsSL \
      "https://awscli.amazonaws.com/awscli-exe-linux-${AWS_CLI_ARCH}.zip" \
      -o awscliv2.zip

    unzip -q awscliv2.zip

    ./aws/install \
      --install-dir /usr/local/aws-cli \
      --bin-dir /usr/local/bin

    rm -rf aws awscliv2.zip

fi

aws --version

# ==========================================
# STEP 2: VERIFY EC2 IAM ROLE
# ==========================================

echo "Checking EC2 IAM role..."

aws sts get-caller-identity

# ==========================================
# STEP 3: GET EKS VERSION
# ==========================================

echo "Getting EKS Kubernetes version..."

EKS_VERSION=$(aws eks describe-cluster \
    --name "dev-cluster" \
    --region "ap-southeast-2" \
    --query "cluster.version" \
    --output text)

echo "EKS Kubernetes version: $EKS_VERSION"

# ==========================================
# STEP 4: INSTALL KUBECTL
# ==========================================

echo "Installing kubectl..."

ARCH=$(uname -m)

if [ "$ARCH" = "x86_64" ]; then
    KUBECTL_ARCH="amd64"
elif [ "$ARCH" = "aarch64" ]; then
    KUBECTL_ARCH="arm64"
else
    echo "Unsupported architecture: $ARCH"
    exit 1
fi

KUBECTL_VERSION=$(curl -fsSL \
    "https://dl.k8s.io/release/stable-${EKS_VERSION}.txt")

curl -fsSLo /tmp/kubectl \
    "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/${KUBECTL_ARCH}/kubectl"

install -o root -g root -m 0755 /tmp/kubectl /usr/local/bin/kubectl

rm -f /tmp/kubectl

kubectl version --client

# ==========================================
# STEP 5: CONFIGURE KUBECONFIG
# ==========================================

echo "Configuring EKS kubeconfig..."

mkdir -p /home/ec2-user/.kube

aws eks update-kubeconfig \
    --region "ap-southeast-2" \
    --name "dev-cluster" \
    --kubeconfig /home/ec2-user/.kube/config

chown -R ec2-user:ec2-user /home/ec2-user/.kube

# ==========================================
# STEP 6: VERIFY INSTALLATION
# ==========================================

echo "=========================================="
echo "AUTOMATIC SETUP COMPLETED"
echo "=========================================="

aws --version
kubectl version --client

ls -l /home/ec2-user/.kube/config

echo "User-data execution completed successfully"

