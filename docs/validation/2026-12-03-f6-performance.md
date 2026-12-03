# F6 性能验收 · 2026-12-03

状态为 Pending。已测量 Linux x86_64 上 GCC 14.2.0 的 C++ Release metadata
路径。使用 `out/build/core-release/application/tests/ananarchiver_metadata_tests <条目数>`
在 Cloud 宿主运行。每个规模分五个独立进程，顺序执行。输入由现有测试程序在
内存中生成。各阶段报告毫秒整数。测试期间同机进行构建，缓存状态未控制。

| 条目 | 索引构建 Median / P95 / Max (ms) | 查询 Median / P95 / Max (ms) | 分页 Median / P95 / Max (ms) | 选择及搜索 Median / P95 / Max (ms) |
| ---: | ---: | ---: | ---: | ---: |
| 1,000 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 | 0 / 0 / 0 |
| 10,000 | 12 / 41 / 41 | 1 / 8 / 8 | 2 / 4 / 4 | 0 / 0 / 0 |
| 100,000 | 197 / 558 / 558 | 72 / 141 / 141 | 62 / 110 / 110 | 42 / 88 / 88 |
| 1,000,000 | 1,720 / 3,021 / 3,021 | 696 / 957 / 957 | 437 / 691 / 691 | 164 / 199 / 199 |

P95 用 nearest-rank 算法，五次观测下等于最大值。0 ms 表示低于工具读数粒度。
百万条目的索引计费为 346,410,320 bytes，最大 API 页传输为 65,524 bytes。
所有子进程的最高 RSS 为 272,424 KiB。原始测量保存到
`out/f6-evidence/metadata-native.json`。

真实归档启动和浏览、Release AOT 帧时间、大文件和小文件吞吐量、CPU、线程、
取消清理、包体积和冷/热缓存仍待测量。Qt Release 与 Flutter Release 对比待
在同一原生系统使用同一依赖清单、数据集、压缩级别和采样方法执行。
