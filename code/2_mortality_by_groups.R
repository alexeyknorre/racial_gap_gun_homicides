source("code/0_initialize_environment.R")

mort <- read.csv("intermediate_data/combined_firearm_mortality_harmonized.csv") 

hom_rate_over_years <- mort %>% 
  group_by(year, source_f) %>% 
  summarise(deaths = sum(deaths, na.rm = T),
            pop = sum(population, na.rm = T),
            sh_hr = deaths / pop * 100000, .groups = "keep") %>% 
  ungroup() 
# Crude rates:
# 1993: 7.20
# 2020: 6.36

total_over_years_race_sex <- mort %>%
  group_by(year, race, sex, source_f) %>% 
  summarise(deaths = sum(deaths, na.rm = T),
            pop = sum(population, na.rm = T),
            sh_hr = deaths / pop * 100000, .groups = "keep") %>% 
  ungroup() 


# Mortality ratios
mort_gap_all_ages <-  mort %>%
  group_by(year, race, sex, source_f) %>% 
  summarise(deaths = sum(deaths, na.rm = T),
            population = sum(population,na.rm = T),
            crude_rate = round(deaths / population * 100000,3),
            .groups = "keep") %>% 
  ungroup() %>% 
  select(year, race, sex, crude_rate, source_f) %>% 
  pivot_wider(names_from = race, values_from = crude_rate) %>% 
  group_by(year, sex) %>% 
  mutate(White = ifelse(is.na(White),
                        na.omit(White),
                        White)) %>% 
  ungroup() %>% 
  mutate(or = `Black`/White) %>% 
  mutate(year = as.factor(year),
         age = "All ages") %>% 
  arrange(year,sex)

mort_gap_all_ages_adj <-  mort %>%
  group_by(year, race, sex,age,source_f) %>% 
  summarise(deaths = sum(deaths, na.rm = T),
            population = sum(population,na.rm = T),
            .groups = "keep") %>% 
  ungroup() %>% 
  select(year, race, sex, deaths, population,age, source_f) %>% 
  pivot_wider(names_from = race, values_from = c("deaths","population")) %>% 
  group_by(year, sex, age) %>% 
  mutate(deaths_White = ifelse(is.na(deaths_White),
                        na.omit(deaths_White),
                        deaths_White),
         population_White = ifelse(is.na(population_White),
                               na.omit(population_White),
                               population_White)) %>% 
  ungroup() %>% 
  mutate(rate_black = deaths_Black/ population_Black * 100000,
         rate_white_unadj = deaths_White / population_White * 100000 ) %>% 
  arrange(year,sex,age) %>% 
  na.omit()

# Save for excess calc
write.csv(mort_gap_all_ages_adj,
          "intermediate_data/combined_firearm_mortality_harmonized_for_excess.csv",
          row.names = F)

# Age standartization using direct method
pop_weights_black <- mort %>% 
  select(year, race,source_f, sex, age, population) %>% 
  filter(race == "Black") %>% 
  select(-race) %>% 
  group_by(year,sex,source_f) %>% 
  mutate(black_pop_share = population / sum(population)) %>% 
  ungroup() %>% 
  arrange(year, sex, age, source_f) %>% 
  select(-population)
  

mort_gap_all_ages_adj <- left_join(mort_gap_all_ages_adj,
                                   pop_weights_black, 
                                   by = join_by(year, sex, age, source_f))
  
mort_gap_ci <- mort_gap_all_ages_adj %>% 
  mutate(rate_white_adj = rate_white_unadj * black_pop_share) %>% 
  group_by(year,sex,source_f) %>% 
  summarise(rate_black = sum(deaths_Black) / sum(population_Black) * 100000,
            rate_white_unadj = sum(deaths_White) / sum(population_White) * 100000,
            rate_white_adj = sum(rate_white_adj),
            pop_white = sum(population_White),
            pop_black = sum(population_Black),
            deaths_white = sum(deaths_White),
            deaths_black = sum(deaths_Black)) %>% 
  ungroup() %>% 
  mutate(deaths_white_adj = round(rate_white_adj * pop_white / 100000)) %>% 
  mutate(or_black_white = round(rate_black / rate_white_adj,2),
         sd_log_or = sqrt(1/deaths_white_adj + 1/deaths_black),
         or_ci_upper = exp(log(or_black_white) + 1.96*sd_log_or),
         or_ci_lower = exp(log(or_black_white) - 1.96*sd_log_or),
         diff = or_black_white - or_ci_upper,
         year = as.factor(year),
         sex = relevel(as.factor(sex),ref = "Male")) %>% 
  select(year, sex, or_black_white,or_ci_lower,or_ci_upper,sd_log_or, diff, source_f) 


mort_wide_selected_ages <-  mort %>%
  filter(age %in% c("15-19","20-24","25-34","35-44")) %>% 
  group_by(year, race, sex, age,source_f) %>% 
  summarise(deaths = sum(deaths, na.rm = T),
            population = sum(population,na.rm = T),
            crude_rate = round(deaths / population * 100000,1),
            .groups = "keep") %>% 
  ungroup() %>% 
  select(year, race, sex, age, crude_rate, source_f) %>% 
  pivot_wider(names_from = race, values_from = crude_rate) %>% 
  group_by(year, sex, age) %>% 
  mutate(White = ifelse(is.na(White),
                               na.omit(White),
                               White)) %>% 
  ungroup() %>% 
  mutate(or = Black/White) %>% 
  mutate(year = as.factor(year)) %>% 
  arrange(sex, age,year,source_f)

# adding rolling mean
mort_wide_selected_ages <- mort_wide_selected_ages %>% 
  group_by(sex, age,source_f) %>% 
  mutate(or_smoothed=zoo::rollmean(or, 3, fill = NA)) %>% 
  ungroup() %>% 
  mutate(sex = relevel(as.factor(sex),ref = "Male"))

# replace first and last with actual value
mort_wide_selected_ages$or_smoothed[
  is.na(mort_wide_selected_ages$or_smoothed)
] <- mort_wide_selected_ages$or[
  is.na(mort_wide_selected_ages$or_smoothed)
]

### Plots
# Crude shooting rates over time
p1 <- ggplot(data = total_over_years_race_sex, 
             aes(x=year,
                 y = sh_hr,
                 linetype = source_f
             )) +
  geom_line() +
  scale_y_continuous(limits = c(0,NA)) +
  facet_wrap(sex~race,scales = "free_y")+
  theme_minimal_grid() +
  labs(x = "",
       y="Crude firearm homicide mortality rate",
       title="",
       linetype = "Race definition") +
  theme(legend.position="bottom")+
  theme(legend.key=element_blank()) +
  scale_linetype_manual(values = c("Bridged race" = 1,
                                   "Single race" = 3,
                                   "Single+mult. race" = 2)) +
  theme(plot.title = element_text(hjust = 0.5)) +
  guides(color=guide_legend(nrow=3,byrow=TRUE))

ggsave("results/fig1_shooting_rates_over_time.pdf",p1,
       height = 7, width = 7)

# Racial gap over time
p2 <- ggplot(data = mort_gap_ci, aes(x = as.factor(year),
                                     y = or_black_white,
                                           group = interaction(sex,source_f),
                                           linetype = source_f,
                                     color = sex))+
  geom_line(linewidth=.5, aes(color = sex)) +
  geom_ribbon(aes(ymin = or_ci_lower, ymax = or_ci_upper),
              fill = "grey80",color = NA,
              alpha = 0.3,outline.type = "full",
              show.legend = FALSE)+
  scale_y_continuous(breaks = seq(1,12,1),limits = c(1,12.5)) +
  scale_x_discrete(breaks = c(seq(1980,2025,5))) +
  scale_color_manual(values = c("black","grey50")) +
  labs(y="Black-White firearm\nhomicide mortality ratio",x="",
       title = "",
       linetype='Race definition',
       color = "Sex")+
  theme_minimal_grid()+
  theme(plot.title = element_text(hjust = 0.5))+
  theme(legend.position="bottom",
        legend.key=element_blank(),
        panel.grid.minor.x = element_line())+
  guides(color=guide_legend(nrow=3,byrow=TRUE),
         linetype=guide_legend(nrow=2,byrow=TRUE)) +
  theme(
    legend.title = element_text(margin = margin(b = 0,r = 3)))


ggsave("results/fig2_race_mortality_gap.pdf",p2,
       height = 5, width = 7)

# Racial gap over time and by age groups
p3 <- ggplot(data = mort_wide_selected_ages %>% mutate(year = as.numeric(as.character(year))),
             aes(x = year, y = or,
                 group = factor(paste(sex,age,source_f)),
                 linetype = source_f))+
  geom_line(linewidth=.5) +
  scale_y_continuous(breaks = seq(1,15,2),
                     limits = c(1,NA)
                     ) +
  scale_x_continuous(breaks = seq(1980,2020,10),limits = c(1979,2023)) +
  labs(y="Firearm homicide mortality ratio",x="",title = "",
       linetype='Race definition')+
  theme_minimal_grid()+
  facet_grid(sex~age,scales = "free_y") +
  theme(legend.position="bottom",
        legend.key=element_blank(),
        panel.grid.minor.x = element_line())+
  guides(linetype=guide_legend(nrow=1,byrow=TRUE))


ggsave("results/fig3_race_mortality_gap_by_age.pdf",p3,
       height = 8, width = 12)


