## Source once, then apply to the intended plot: p <- p + theme_nature()
## Export with save_nature_pdf(p, "figure.pdf", width = NATURE_W1, height = ...).
library(ggplot2)

## Nature Research figure widths (inches)
NATURE_W1 <- 88 / 25.4 # 1 column
NATURE_W2 <- 180 / 25.4 # 2 columns

## ggplot linewidth that renders as 0.5 pt after svglite -> rsvg_pdf
## (1 linewidth = .pt svg px, 1 svg px = 0.75 pt).
NATURE_LINEWIDTH <- 0.5 / (.pt * 0.75)

## geom_point(size) for legend glyphs (~3 pt marker)
NATURE_LEGEND_POINT_SIZE <- 1

theme_nature <- function(base_size = 6, base_family = "Arial") {
  theme_bw(base_size = base_size, base_family = base_family) +
    theme(
      plot.margin = margin(3, 3, 3, 3, unit = "pt"),
      panel.grid = element_blank(),
      panel.border = element_blank(),
      axis.line = element_line(color = "black", linewidth = NATURE_LINEWIDTH),
      axis.ticks = element_line(color = "black", linewidth = NATURE_LINEWIDTH),
      plot.title = element_text(
        size = 6,
        hjust = 0.5,
        margin = margin(b = 4.8, unit = "pt")
      ),
      axis.title = element_text(size = 6),
      axis.title.x = element_text(margin = margin(t = 4, unit = "pt")),
      axis.title.y = element_text(margin = margin(r = 4, unit = "pt")),
      axis.text = element_text(color = "black", size = 5),
      axis.text.x = element_text(margin = margin(t = 1, unit = "pt")),
      axis.text.y = element_text(margin = margin(r = 1, unit = "pt")),
      axis.ticks.length = unit(2, "pt"),
      legend.text = element_text(
        size = 5,
        margin = margin(l = 1.5, unit = "pt")
      ),
      legend.title = element_text(size = 6),
      legend.background = element_blank(),
      legend.key = element_blank(),
      legend.key.width = unit(4, "pt"),
      legend.key.height = unit(5.4, "pt"),
      legend.key.spacing = unit(0, "pt"),
      legend.box.spacing = unit(6, "pt"),
      legend.spacing.x = unit(0, "pt"),
      legend.margin = margin(t = 0, r = 2, b = 5, l = 0, unit = "pt"),
      strip.text = element_text(size = 6),
      strip.background = element_blank(),
      plot.subtitle = element_text(size = 5),
      plot.caption = element_text(size = 5)
    )
}

## Save as a vector PDF via svglite and rsvg.
## width/height in inches; defaults to 1-column width.
save_nature_pdf <- function(
  plot,
  file,
  width = NATURE_W1,
  height = NATURE_W1 / 2
) {
  svg_tmp <- tempfile(fileext = ".svg")
  on.exit(unlink(svg_tmp), add = TRUE)
  ggsave(
    filename = svg_tmp,
    plot = plot,
    width = width,
    height = height,
    units = "in",
    device = svglite::svglite
  )
  rsvg::rsvg_pdf(svg_tmp, file = file)
  invisible(file)
}
