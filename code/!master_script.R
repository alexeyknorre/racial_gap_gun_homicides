# Set the working directory from the absolute path to this script
if(!require("this.path",quietly = T)){
  install.packages("this.path")
  library(this.path)
}

# Use this.path to infer the directory of this script and set the working dir
current_dir <- this.dir()
setwd(file.path(current_dir,"../"))

callr::rscript("code/0_initialize_environment.R")
callr::rscript("code/1_prepare_data.R")
callr::rscript("code/2_mortality_by_groups.R")
callr::rscript("code/3_calculate_excess_deaths.R")
