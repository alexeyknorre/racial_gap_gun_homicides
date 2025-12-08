source("code/0_initialize_environment.R")

mort <- read.csv("intermediate_data/combined_firearm_mortality_harmonized_for_excess.csv")

# Total record of Black and White deaths 1979-2023
mort_excess <- mort %>% 
  mutate(deaths_counterfactual = round(rate_white_unadj / 100000 * population_Black)) %>% 
  mutate(deaths_actual = deaths_Black,
         deaths_excess = deaths_actual - deaths_counterfactual) %>% 
  select(year, sex, age,
         deaths_actual,deaths_counterfactual, deaths_excess, source_f)

tab_excess_plot <- mort_excess %>% 
  select(year,sex,age,deaths_excess, source_f) %>% 
  pivot_wider(names_from = source_f,
              values_from = deaths_excess) %>% 
  janitor::clean_names() %>% 
  group_by(year) %>% 
  summarise(excess_single = sum(single_race),
            excess_bridged = sum(bridged_race),
            excess_single_mult = sum(single_mult_race)) %>% 
  ungroup() 


tab_excess_plot_long <- mort_excess %>% 
  select(year,sex,age,deaths_excess, source_f) %>% 
  group_by(year, source_f) %>% 
  summarise(deaths_excess = sum(deaths_excess)) %>% 
  ungroup() 

# Total records
tab_excess_data_wide <- mort_excess %>% 
  mutate(threeyear = case_when(
    year %in% 1991:1993 ~ "1991-1993",
    year %in% 2018:2020 ~ "2018-2020",
    year %in% 2021:2023 ~ "2021-2023",
  )) %>% 
  filter(source_f != "Single race") %>% 
  filter(!(year %in% 2018:2020 & source_f == "Single+mult. race"))

tab_excess_data <- tab_excess_data_wide %>% 
  filter(!is.na(threeyear)) %>% 
  pivot_longer(cols = deaths_actual:deaths_excess) %>% 
  group_by(threeyear, age, name) %>% 
  summarise(count = sum(value)) %>% 
  ungroup() %>% 
  pivot_wider(names_from = c("name","threeyear"),
            values_from = count)

tab_excess_totals <- tab_excess_data %>% 
  dplyr::select(-age) %>% 
  colSums()

tab_excess <- rbind(tab_excess_data,
                    c(NA, tab_excess_totals))
tab_excess[nrow(tab_excess),1] <- "Total"

### Plot and table
p3 <- ggplot(tab_excess_plot_long,
             aes(x=year,
                 y=deaths_excess,
                 group = source_f,
                 linetype = source_f)) +
  geom_line() +
  geom_point(size = 1)+
  theme_minimal_grid() +
  labs(y="Excess Black deaths from firearm homicides\n(all ages)",
       x= "",
       title = "",
       linetype = "Race definition") +
  scale_y_continuous(limits = c(0,12000),labels = scales::comma,n.breaks = 12) +
  scale_x_continuous(breaks = seq(1980,2024,4)) +
  scale_color_manual(values = c("black","red","blue")) +
  theme(legend.position="bottom",legend.box="vertical")+
  theme(legend.key=element_blank()) +
  theme(plot.title = element_text(hjust = 0.5)) +
  guides(color=guide_legend(nrow=3,byrow=TRUE))

ggsave("results/fig4_excess_deaths.pdf", p3,
       height = 5, width = 7)

kbl(tab_excess,
    booktabs = F,
    label = "excess",
    caption = "Excess Firearm Homicide of Black Population",
    centering = T,
    align = c("crrrrrrrrr"),linesep = c(""),
    col.names = c("Age group",rep(c("Actual",
                                  "Counterfactual",
                                  "Excess"),
                                  times = 3, each = 1)),
    format.args = list(big.mark = ","),
    format = "latex"
    ) %>% 
  add_header_above(c(" " = 1,"1991-93" = 3, "2018-20" = 3,"2021-23" = 3)) %>% 
  add_header_above(c(" " = 1,"Firearm homicide deaths" = 9)) %>% 
  save_kable("results/tab_excess_deaths_threeyear.tex")

