# k-schema-validate

K0383 · 字段约束生成 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

生成可重载的 JSON 字段约束模型并执行。解析可达的本地 $defs 或 definitions 单级命名引用及嵌套引用链，拒绝循环，报告转义字段路径。支持对象、数组、可选字段、nullable、额外属性、字符串枚举和长度、整数区间等。限制每份输入和输出 1 MiB，展开深度 30。不实现远程引用、组合语义、完整 JSON Schema、正则或任意精度数字。未检查不可达定义。

## 使用与验证

在消费项目运行 `k add kense-labs/k-schema-validate` 和 `k lock`，然后在源码中使用 `import schema_validate;`。

[实现](schema_validate.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

三种下界与三种区间宽度、必填、可空、本地引用、九种数据组合。核对状态、错误路径、重复生成字节和引用展开。另测文件重载、多级引用、循环、缺失、数组、枚举、Unicode、错误时保留已有模型。未穷尽所有文档结构与资源耗尽。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
