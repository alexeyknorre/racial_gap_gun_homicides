# Replication package for paper on racial gap in firearm homicide mortality in the U.S. (1979-2023)

## Overview

The replication package includes R scripts that generate the analytical dataset and conduct analyses of firearm mortality by sex, age, race, and year based on CDC WONDER data.

## Quick Start

1.  Download the repository

<!-- -->

a)  Scroll up, find and click green button `<>Code` -\> `Download ZIP`
b)  Alternatively, run in R:

```         
download.file(url = "https://github.com/alexeyknorre/racial_gap_gun_homicides/archive/master.zip", destfile = "replication_package_racial_gap_gun_homicides.zip")
unzip(zipfile = "replication_package_racial_gap_gun_homicides.zip")
```

2.  Run `!master_file.R` within /code folder:

```         
source("code/!master_script.R")
```

This will create folders `intermediate_data` and `results`, prepare the data, and analyze and save the figures and the table.

## Underlying data

We downloaded raw datasets on firearm homicide deaths and underlying population from [CDC WONDER](https://wonder.cdc.gov) and stored them in /raw_data folder. Specifically, we queried Compressed Mortality (1979-1998), Compressed Mortality (1999-2016), Underlying Cause of Death (1999-2020), Underlying Cause of Death (1999-2020), Underlying Cause of Death (2018-2023, single-race categories), broken down by year, age group, sex, and race. In our queries, we requested only those deaths that are classified as "Homicide" for Injury Intent and "Firearm" for Injury Mechanism.

## Structure of repository
``` bash
├── code
│   ├── !master_script.R # Set up working dir, execute script below 
│   ├── 0_initialize_environment.R # Install/load packages, create folders
│   ├── 1_prepare_data.R # Process WONDER data and save as .csv in /intermediate_data
│   ├── 2_mortality_by_groups.R # Calculate mortality ratios and create figures
│   └── 3_calculate_excess_deaths.R # Calculate excess deaths and create figure and table
├── raw_data
│   ├── Compressed Mortality, 1979-1998.txt
│   ├── Compressed Mortality, 1999-2016.txt
│   ├── Underlying Cause of Death, 1999-2020.txt
│   └── Underlying Cause of Death, 2018-2023, Single Race.txt
└── README.md
```
