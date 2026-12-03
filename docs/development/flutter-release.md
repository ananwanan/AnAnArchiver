# LiteArc 0.1.0-alpha.1 发布准备

**NOT_READY_FOR_RELEASE**。Windows x64 Portable 是首个公开预览的目标。
发布状态和内部候选包命令见 [Windows 打包指南](../../packaging/windows/README.md)。
Core/Qt 的历史构建流程继续通过原有手动 workflow 运行。

版本定义在 [Flutter pubspec](../../frontend/flutter/pubspec.yaml)。CMake 使用
数字三段，About 和应用来源记录使用带 alpha 后缀的产品版本。Windows PE
数字字段使用数字三段和 build ordinal，字符串字段保留完整产品版本。
后续 MSIX 应使用合法的数字包版本，macOS 的 short version 和 build number
应分别验证为数字产品版本和 build ordinal。

公开前需审查项目许可证、分发依赖及 notices、完整 SPDX SBOM、漏洞扫描和
原生依赖扫描命中待审查，见 [安全验收记录](../validation/2026-12-03-f6-security.md)。
Windows 原生验收证据。候选 ZIP 的文件清单和 SHA-256 验证方式见打包指南。
CI 中的 Profile 集成测试和 Release 启动检查分别记录。干净机器的系统版本、
长路径和日常归档操作另行验收。原生 Installer、MSIX、Linux 和 macOS
附件须通过各自验收后才能加入预览版。

维护者录入验收证据和授权后，可在 GitHub Actions 页面手动触发 **Flutter Windows
candidate**。内部 workflow 使用只读仓库权限。公开准备需要实际 ZIP、
`SHA256SUMS.txt`、`build-manifest.json` 和完整的 `sbom.spdx.json`。
在最终候选提交及验收清单核对完成后，维护者可运行以下命令。

```bash
git tag -a v0.1.0-alpha.1 <verified-candidate-commit> -m "LiteArc v0.1.0-alpha.1"
git push origin refs/tags/v0.1.0-alpha.1
gh release create v0.1.0-alpha.1 --verify-tag --draft --prerelease \
  --title "LiteArc v0.1.0-alpha.1" --notes-file docs/development/flutter-release-notes.md
gh release upload v0.1.0-alpha.1 \
  LiteArc-0.1.0-alpha.1-windows-x64-portable.zip SHA256SUMS.txt build-manifest.json sbom.spdx.json
```

审查草稿和实际附件后在 GitHub 上发布预览版。
