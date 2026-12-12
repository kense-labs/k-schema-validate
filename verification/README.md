# 有限域契约验证

- 实现提交 `0c9ddb2812634e8e4bea40144e599cdb92705468`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为生成可重载的 JSON 字段约束模型并执行。解析可达的本地 $defs 或 definitions 单级命名引用及嵌套引用链，拒绝循环，报告转义字段路径。支持对象、数组、可选字段、nullable、额外属性、字符串枚举和长度、整数区间等。限制每份输入和输出 1 MiB，展开深度 30。不实现远程引用、组合语义、完整 JSON Schema、正则或任意精度数字。未检查不可达定义。
- [独立判据及枚举](model.k) 生成 648 个观察值，期望为真的有 216 个，为假的有 432 个。
- 输入边界为三种下界与三种区间宽度、必填、可空、本地引用、九种数据组合。核对状态、错误路径、重复生成字节和引用展开。另测文件重载、多级引用、循环、缺失、数组、枚举、Unicode、错误时保留已有模型。未穷尽所有文档结构与资源耗尽。
- 契约文件 SHA-256 为 `b6197ba4c43524edcc3eda48476f4d95829a0de94de01a23bd9a03622e63c758`。

## 结果

```text
states: 1295 generated, 648 distinct, 0 left on queue, depth 2
actions (times enabled): Done=647 Evaluate=647
VERDICT: PASS
states: 1297 generated, 649 distinct, 0 left on queue, depth 2
actions (times enabled): Done=648 Evaluate=648
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `n <= p.vals[b].ival` 改为 `n < p.vals[b].ival` 后，第 3 号观察值出现反例。预期 1，实际 0，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
