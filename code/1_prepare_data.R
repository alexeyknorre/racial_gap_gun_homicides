source("code/0_initialize_environment.R")

### Data preparation and merge

preprocess_mortality_data <- function(file_path, source){
  mort <- read.delim(file_path)
  if (source %in% c("UCD_9920","UCD_1823_6")) {
    mort$Age.Group.Code <- mort$Five.Year.Age.Groups.Code
    mort$Age.Group <- mort$Five.Year.Age.Groups
    mort$Five.Year.Age.Groups.Code <- NULL
    mort$Five.Year.Age.Groups <- NULL
  }
  
  if (source == "UCD_1823_6") {
    mort$Race <- mort$Single.Race.6
    mort$Race.Code <- mort$Single.Race.6.Code
    mort$Single.Race.6 <- NULL
    mort$Single.Race.6.Code <- NULL
    
    mort$Gender <- mort$Sex
    mort$Gender.Code <- mort$Sex.Code
    mort$Sex <- NULL
    mort$Sex.Code <- NULL
    
  }
  

   suppressWarnings(
     mort <- mort %>% 
    filter(!(Notes == "Total") & Notes =='') %>% 
    mutate(Deaths = as.numeric(Deaths),
           Population = as.numeric(Population),
           crude_rate = round(Deaths / Population * 100000,1),
           source = source)
    )
  return(mort)
}

mort_cm_7998 <- preprocess_mortality_data("raw_data/Compressed Mortality, 1979-1998.txt",
                                          "CM7998")

mort_cm_9916 <- preprocess_mortality_data("raw_data/Compressed Mortality, 1999-2016.txt",
                                          "CM9916")

mort_cm <- data.table::rbindlist(list(mort_cm_7998,
                                      mort_cm_9916),
                                 use.names = T)


mort_ucd_9920 <- preprocess_mortality_data("raw_data/Underlying Cause of Death, 1999-2020.txt",
                                          "UCD_9920") %>% 
  filter(Year %in% 2017:2020)

mort_ucd_1823_6 <- preprocess_mortality_data("raw_data/Underlying Cause of Death, 2018-2023, Single Race.txt",
                                           "UCD_1823_6") 


morts <- data.table::rbindlist(list(mort_cm,
                                    mort_ucd_9920,
                                    mort_ucd_1823_6),
                               use.names = T)

morts <- morts %>% 
  mutate(Age.Group.Code = ifelse(Age.Group.Code %in% c("1","1-4","5-9"),
                                 "0-9",Age.Group.Code),
         Age.Group.Code = ifelse(Age.Group.Code %in% c("25-29","30-34"),
                                 "25-34",Age.Group.Code),
         Age.Group.Code = ifelse(Age.Group.Code %in% c("35-39","40-44"),
                                 "35-44",Age.Group.Code),
         Age.Group.Code = ifelse(Age.Group.Code %in% c("45-49","50-54"),
                                 "45-54",Age.Group.Code),
         Age.Group.Code = ifelse(Age.Group.Code %in% c("55-59","60-64"),
                                 "55-64",Age.Group.Code),
         Age.Group.Code = ifelse(Age.Group.Code %in% c("65-69","70-74"),
                                 "65-74",Age.Group.Code),
         Age.Group.Code = ifelse(Age.Group.Code %in% c("75-79","80-84"),
                                 "75-84",Age.Group.Code),
         Age.Group.Code = ifelse(Age.Group.Code %in% c("85-89","90-94","95-99","100+"),
                                 "85+",Age.Group.Code)) %>% 
  group_by(Race,Year, Age.Group.Code, Gender, source) %>% 
  summarise(Deaths = sum(Deaths, na.rm = T),
            Population = sum(Population, na.rm = T),
            crude_rate = round(Deaths / Population * 100000,1), .groups = "keep") %>% 
  ungroup()

## Filter for Blacks and Whites + harmonization

morts_narrow <- morts %>% 
  filter(Race %in% c("White","Black or African American")) %>% 
  select(-crude_rate)
  

morts_wide <- morts %>% 
  filter(Race %in% c("White","Black or African American","More than one race")) %>% 
  filter(source == "UCD_1823_6")

# Harmonization

morts_wide_harmnzd <- morts_wide %>% 
  mutate(deaths_add = ifelse(Race == "More than one race",
                             Deaths,
                             NA),
         pop_add = ifelse(Race == "More than one race",
                             Population,
                             NA)) %>% 
  group_by(Year,Gender,Age.Group.Code) %>% 
  tidyr::fill(deaths_add,.direction = "downup") %>% 
  tidyr::fill(pop_add,.direction = "downup") %>% 
  mutate(Deaths = Deaths + deaths_add,
         Population = Population + pop_add,
         source = "UCD_1823_6_wide") %>% 
  filter(Race != "More than one race") %>% 
  select(-crude_rate,-deaths_add,-pop_add) %>% 
  ungroup()

morts_harmnzd <- rbind(morts_narrow,
                       morts_wide_harmnzd) %>% 
  arrange(Year, Race, Gender, Age.Group.Code, source) %>% 
  filter(!(Age.Group.Code %in% c("NS","85+"))) %>% 
  mutate(Gender = relevel(as.factor(Gender),ref = "Male"),
         source_f = ifelse(source %in% c("CM7998",
                                         "CM9916",
                                         "UCD_9920"),
                           "Bridged race",
                           "Single race"),
         source_f = ifelse(source == 'UCD_1823_6_wide',
                           "Single+mult. race",source_f),
         source_f = relevel(as.factor(source_f),ref = "Bridged race"),
         Race = ifelse(Race == "Black or African American","Black",Race)) %>% 
  transmute(year = Year,
            race = Race,
            sex = Gender,
            age = Age.Group.Code,
            source,
            source_f,
            deaths = Deaths,
            population = Population)

write.csv(morts_harmnzd,
          "intermediate_data/combined_firearm_mortality_harmonized.csv",
          row.names = F)