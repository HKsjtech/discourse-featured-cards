# card-rendering Specification

## Purpose

定义单张特色卡片的对外可见渲染规则：哪些字段受主题设置控制显示、标签链接与图片的派生方式、分类标签的截断显示，以及整张卡片跳转的链接目标。

## Requirements

### Requirement: 卡片字段受主题设置控制

卡片 SHALL 依据 `show_tag`、`show_image`、`show_category_link`、`show_title`、`show_excerpt`、`show_author` 分别决定标签、图片、分类链接、标题、摘要、作者区块是否渲染。任一开关关闭时，对应区块 MUST 不渲染。

#### Scenario: 关闭标签时不显示标签
- **WHEN** 主题设置 `show_tag` 为关闭
- **THEN** 卡片不渲染标签区块

#### Scenario: 开启标题时显示标题
- **WHEN** 主题设置 `show_title` 为开启
- **THEN** 卡片标题显示主题标题文本

#### Scenario: 仅有摘要时才显示摘要
- **WHEN** `show_excerpt` 开启且主题有摘要
- **THEN** 摘要区块渲染该主题摘要

### Requirement: 标签链接指向主题匹配的标签

当 `show_tag` 开启时，卡片 SHALL 展示主题标签中属于 `featured_tags` 集合的标签，且该标签链接 SHALL 指向对应的标签页 `/tag/<tag>`。

#### Scenario: 标签链接到标签页
- **WHEN** 主题含有一个属于 `featured_tags` 的标签 `featured`
- **THEN** 卡片展示该标签且链接指向 `/tag/featured`

### Requirement: 图片渲染与回退

当 `show_image` 开启且主题有缩略图时，卡片 SHALL 渲染图片并提供一个覆盖多种像素密度的 `srcset`；当主题无缩略图时，SHALL 渲染占位区块。

#### Scenario: 有缩略图时渲染图片
- **WHEN** `show_image` 开启且主题存在缩略图
- **THEN** 卡片渲染图片并带有 `srcset`

#### Scenario: 无缩略图时渲染占位
- **WHEN** `show_image` 开启但主题没有缩略图
- **THEN** 卡片渲染占位区块

### Requirement: 分类标签截断显示

当 `show_category_link` 开启时，卡片 SHALL 显示主题分类名，并按设备视图截断：移动端超过 11 个字符、桌面端超过 17 个字符时以省略号结尾；长度不超限时 SHALL 完整显示分类名。

#### Scenario: 移动端超长分类名截断
- **WHEN** 移动端显示且分类名长度超过 11 个字符
- **THEN** 分类名显示前 11 个字符并以省略号结尾

#### Scenario: 桌面端超长分类名截断
- **WHEN** 桌面端显示且分类名长度超过 17 个字符
- **THEN** 分类名显示前 17 个字符并以省略号结尾

#### Scenario: 短分类名不截断
- **WHEN** 分类名长度未超过当前视图的阈值
- **THEN** 分类名完整显示

### Requirement: 分类链接地址回退

分类链接 SHALL 优先使用分类自带的 `url`；当其缺失但存在 `slug` 与 `id` 时，SHALL 回退为 `/c/<slug>/<id>`；两者都不可得时 SHALL 不渲染可用的分类链接地址。

#### Scenario: 使用分类自带 url
- **WHEN** 主题分类带有 `url`
- **THEN** 分类链接使用该 `url`

#### Scenario: 回退到 slug 与 id
- **WHEN** 分类无 `url` 但存在 `slug` 与 `id`
- **THEN** 分类链接为 `/c/<slug>/<id>`

### Requirement: 卡片主题链接目标

整张卡片的链接 SHALL 指向主题中有链接帖号时的对应帖子地址；若无该帖号，SHALL 指向主题的最后未读地址。

#### Scenario: 有链接帖号
- **WHEN** 主题存在 `linked_post_number`
- **THEN** 卡片链接指向该帖号对应的帖子地址

#### Scenario: 无链接帖号
- **WHEN** 主题不存在 `linked_post_number`
- **THEN** 卡片链接指向主题的最后未读地址
