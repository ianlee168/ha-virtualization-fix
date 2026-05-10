#!/bin/bash
# Recovery script — 恢复原始 VM XML
# 用法: bash restore.sh [VM名称]

VM_NAME="${1:-Home Assistant}"
BACKUP="/tmp/ha_vm_backup.xml"

if [ ! -f "$BACKUP" ]; then
  echo "❌ 找不到备份文件: $BACKUP"
  echo "需要先运行过 script.sh 才有备份"
  exit 1
fi

echo "恢复 VM $VM_NAME 的 XML 配置..."
virsh -c qemu:///system define "$BACKUP"
echo "✅ 已恢复"
echo "启动 VM: virsh -c qemu:///system start \"$VM_NAME\""
