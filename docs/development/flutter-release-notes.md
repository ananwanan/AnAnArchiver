# LiteArc v0.1.0-alpha.1

## 简体中文

首个 Flutter 桌面预览版。轻匣提供归档目录浏览、Unicode 搜索和排序、
全部或选中解压、覆盖和取消处理，以及由后端能力决定的归档创建。
Windows x64 Portable 为本次预览目标。解压整个目录后运行 LiteArc.exe。
设置和最近打开记录可保存在用户配置目录中。

ZIP、7z 和 TAR 系列的创建选项以界面显示的后端能力为准。打开目录和
实际提取数据是不同操作。加密归档支持取决于格式和加密方法，已验证
的流程包括 AES ZIP 密码提示与重试。独立完整性测试、归档内部编辑、
文件预览和 Flutter Android 尚未提供。其他桌面平台待原生验收。

## English

This is the first Flutter desktop preview. LiteArc browses archive folders,
supports Unicode search and sorting, extracts selected entries or whole
archives, and creates archives using the active backend's capabilities.
Windows x64 Portable is the preview target. Extract the entire directory and
run LiteArc.exe. Preferences and recent archives may be stored in your profile.

The create dialog lists the available ZIP, 7z, and TAR-family options. Browsing
an archive and extracting its payload are separate operations. Encryption
support varies by format and encryption method. The AES ZIP password prompt
and retry flow has been exercised. Independent archive integrity testing,
in-archive editing, file preview, and Flutter Android remain outside the
preview. Other desktop platforms await native acceptance.
