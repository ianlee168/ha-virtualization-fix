# HA OS Virtualization Warning Fix

## 解决 Home Assistant OS 在 KVM/QEMU (Unraid/Proxmox) 下的黄色报错：

> **不支持的系统 - 虚拟化的操作系统映像不正确**

## 一句话

在 VM XML 的 `<features>` 里加上 `<kvm><hidden state="on"/></kvm>`，让 KVM 对 HA OS 隐藏虚拟化特征。

## 详细步骤

看 [SKILL.md](SKILL.md) 或仓库里的 [script.sh](script.sh)

## 原理

HA OS 的 `haos-detect` 会检测 CPUID 里的 `KVMKVMKVM\0\0\0` 签名。这个 fix 让 KVM 隐藏这个签名，HA OS 就以为自己在裸机上运行。

## 兼容性

✅ 已验证：Unraid 7.x + HA OS 17.3 + HA Core 2026.5.x
⚠️ 未来 HA OS 版本可能加入新的检测手段
