#!/bin/bash
# HA OS Virtualization Warning Fix — 一键修复脚本
# 适用于 KVM/QEMU (Unraid/Proxmox) 上运行的 Home Assistant OS
#
# 用法:
#   1. 先停掉 HA VM
#   2. ssh 到 hypervisor 宿主机 (Unraid/Proxmox)
#   3. 运行本脚本

set -e

VM_NAME="${1:-Home Assistant}"
BACKUP="/tmp/ha_vm_backup.xml"
XML_FILE="/tmp/ha_vm_fixed.xml"

echo "===== HA OS 虚拟化报错修复 ====="
echo "VM 名称: $VM_NAME"
echo "备份: $BACKUP"
echo ""

# 1. 备份原始 XML
echo "[1/4] 备份当前 VM XML..."
virsh -c qemu:///system dumpxml "$VM_NAME" > "$BACKUP"
echo "  ✅ 已备份到 $BACKUP"

# 2. 读取并修改
echo "[2/4] 添加 <kvm><hidden/></kvm> 到 features 段..."

# 使用 sed 在 </hyperv> 后面插入 kvm hidden
cp "$BACKUP" "$XML_FILE"
sed -i 's|</hyperv>|</hyperv>\n    <kvm>\n      <hidden state="on"/>\n    </kvm>|' "$XML_FILE"

# 3. 验证
echo "[3/4] 验证修改..."
if grep -q '<hidden state="on"/>' "$XML_FILE"; then
  echo "  ✅ kvm hidden 已添加"
  grep -A3 '<kvm>' "$XML_FILE"
else
  echo "  ❌ 修改失败！恢复备份中..."
  cp "$BACKUP" "$XML_FILE"
  exit 1
fi

# 4. 应用新 XML
echo "[4/4] 应用新配置..."
virsh -c qemu:///system define "$XML_FILE" > /dev/null
echo "  ✅ VM 配置已更新"

echo ""
echo "===== 下一步 ====="
echo "启动 VM: virsh -c qemu:///system start \"$VM_NAME\""
echo "等待 ~60s 后检查 HA Settings → System，黄色警告应已消失"
echo ""
echo "恢复方法（如果需要）:"
echo "  virsh -c qemu:///system define $BACKUP"
echo "  virsh -c qemu:///system start \"$VM_NAME\""
