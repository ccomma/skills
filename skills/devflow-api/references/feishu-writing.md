# 输出到飞书

用户要求飞书文档，或给出已有的飞书接口文档时阅读。Markdown 文件是源文件，飞书文档由它导入。

具体命令和格式要求以 `lark-doc` 技能为准，这里只写步骤和容易出错的地方。

## 新建飞书文档

1. 复制一份 Markdown 用于导入，在副本上做下面的转义。源文件保持标准 Markdown。
2. 导入时 Markdown 里的尖括号会被当成标签。类型名里的 `<` 要转义，例如 `List\<Long\>`。表格单元格里的竖线写成 `\|`。
3. 用 `lark-cli docs +create --doc-format markdown --title "<文档标题>" --content "@./draft.md" --as user` 创建，先读 `lark-doc` 的 Markdown 格式参考。
4. 文档名用 `{项目}-前端接口文档-v1-{作者}`。
5. 需要放进知识库时，用 `lark-wiki` 技能把文档移到参考文档的同级目录。父节点用 `lark-cli wiki +node-get --node-token <参考文档节点> --as user` 查询。没有参考文档时，放在技术方案所在目录。
6. 创建后用 `lark-cli docs +fetch --doc <链接> --doc-format markdown --as user` 读回，核对接口数量和表格是否完整。

## 更新已有的飞书文档

1. 用 `--doc-format markdown` 读出原文，在 Markdown 上修改。
2. 修改后按 `lark-doc` 技能的更新流程写回。只替换改动的小节，不整篇覆盖，这样能保留评论和别人的修改。
3. 按小节替换时注意两点：修改标题文字后该标题的块 ID 会变，文档内指向它的链接要重新取 ID；从文档末尾往前替换，先做的替换才不会影响后面要用的块 ID。
4. 在变更记录里加一条。
