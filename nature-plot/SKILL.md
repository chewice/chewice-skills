---
name: nature-plot
description: 仅当用户明确调用 nature-plot 时使用。在 R 中为 ggplot2 科研图应用 Nature 风格主题，并按单栏或双栏尺寸导出矢量 PDF。
---

# Nature 风格绘图

绘图前加载随技能提供的 [theme_nature.R](scripts/theme_nature.R)。脚本依赖 `ggplot2`，加载时会调用 `theme_set()`，将当前 R 会话的默认主题设为 Arial、白底、无网格和开放式坐标轴。已有图对象可用 `p + theme_nature()` 显式应用主题。保留原图的数据映射和统计图层。

下面的示例从技能目录运行。在项目中使用时，将 `source()` 的路径替换为该技能脚本的实际路径。

```r
source("scripts/theme_nature.R")

p <- ggplot(mtcars, aes(wt, mpg)) +
  geom_point() +
  labs(x = "Weight (1000 lb)", y = "Fuel economy (mpg)")

save_nature_pdf(p, "figure.pdf", width = NATURE_W1, height = 2.2)
```

- **栏宽与导出。** `save_nature_pdf()` 的宽高单位为英寸。单栏用 `NATURE_W1`（88 mm），双栏用 `NATURE_W2`（180 mm），高度按图的内容确定。导出 PDF 还需要 `svglite` 和 `rsvg`。
- **点图例。** 如需缩小图例中的点，给实际映射的美学属性设置图例。例如，对映射到 `colour` 的分组使用 `guides(colour = guide_legend(override.aes = list(size = NATURE_LEGEND_POINT_SIZE)))`。图中的数据点保留原大小。
