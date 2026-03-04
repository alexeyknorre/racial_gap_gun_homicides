# No group_by/summarize friendly warnings
options(dplyr.summarise.inform = FALSE)

# Pacman for packages install/load
if(!require("pacman",quietly = T)){
  install.packages("pacman")
  library(pacman)
}
p_load(char = c("callr",
                "dplyr",
                "tidyr",
                "ggplot2",
                "data.table",
                "ggpubr",
                "janitor",
                "cowplot",
                "knitr",
                "kableExtra"))

# Create folders if they are not there
invisible(lapply(c("results",
         "intermediate_data"),
       \(x) {if (!dir.exists(x)) {dir.create(x)}}))


