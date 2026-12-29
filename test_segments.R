library(dplyr)
source("segments.R")
customers <- data.frame(
  Gender = c("A", "B", "A", NA), Age_Group = factor(c("Young", "Older", "Young", "Older")),
  Age = c(20, 50, 25, 60), Annual.Income..k.. = c(30, 60, 40, 70),
  Spending.Score..1.100. = c(40, 70, 60, 50), Cluster_Kmeans = c(1, 2, 1, 2)
)
customers$Income_to_Age <- with(customers, Annual.Income..k.. / Age)
customers$Spending_to_Income <- with(customers, Spending.Score..1.100. / Annual.Income..k..)
points <- data.frame(PC1 = c(-1, 1, -2, 2), PC2 = c(1, 2, 3, 4))
rows <- cohort_rows(customers, points, "Gender", "A")
report <- profile_clusters(customers[rows, ], "Cluster_Kmeans")
stopifnot(
  identical(rows, c(1L, 3L)), nrow(report) == 1, report$Count == 2,
  report$Avg_Spending == 50,
  identical(cohort_rows(customers, points, "Age_Group", "Older"), c(2L, 4L)),
  identical(cohort_rows(customers, points, "None", "A"), 1:4),
  identical(cohort_rows(customers, points, "Gender", "All"), 1:4),
  !length(cohort_rows(customers, points, "Gender", "missing")),
  inherits(try(cohort_rows(customers, points[4:1, ], "None", "All"), silent = TRUE), "try-error")
)
cat("Group A: 2 of 4 customers, mean spending score 50\n")

if ("--app" %in% commandArgs(trailingOnly = TRUE)) {
  library(shiny)
  library(plotly)
  library(DT)
  runApp(segment_app(customers, points, "Cluster_Kmeans"), launch.browser = TRUE)
}
