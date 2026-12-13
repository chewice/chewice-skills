---
name: nature-plot
description: 仅当用户明确调用 nature-plot 时使用。在 R 中为 ggplot2 科研图应用 Nature 风格主题，并按单栏或双栏尺寸导出矢量 PDF。
---

# Nature 风格绘图

加载 [theme_nature.R](scripts/theme_nature.R)，用 `p + theme_nature()` 只改变目标图的样式。保留数据映射和统计图层。默认使用 Arial、白底、无网格和开放式坐标轴。仅在明确要求统一整个会话时使用 `theme_set(theme_nature())`。

从技能目录运行示例。项目内改用脚本实际路径。

```r
source("scripts/theme_nature.R")

p <- ggplot(mtcars, aes(wt, mpg)) +
  geom_point() +
  labs(x = "Weight (1000 lb)", y = "Fuel economy (mpg)") +
  theme_nature()

save_nature_pdf(p, "figure.pdf", width = NATURE_W1, height = 2.2)
```

- **栏宽与导出。** `save_nature_pdf()` 的宽高单位为英寸。单栏用 `NATURE_W1`（88 mm），双栏用 `NATURE_W2`（180 mm），高度按图的内容确定。导出 PDF 还需要 `svglite` 和 `rsvg`。
- **点图例。** 只缩小图例中的点时，按实际映射修改图例。颜色分组可用 `guides(colour = guide_legend(override.aes = list(size = NATURE_LEGEND_POINT_SIZE)))`。图中的数据点保留原大小。
