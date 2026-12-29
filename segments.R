cohort_rows <- function(customers, points, group, value) {
  if (nrow(customers) != nrow(points) ||
      !identical(rownames(customers), rownames(points))) {
    stop("Customer and PCA row identifiers must match in order.")
  }
  if (group == "None") return(seq_len(nrow(customers)))
  if (!group %in% c("Gender", "Age_Group") || !group %in% names(customers)) {
    stop("Unknown subgroup variable.")
  }
  if (value == "All") return(seq_len(nrow(customers)))
  which(as.character(customers[[group]]) == value)
}

profile_clusters <- function(data, cluster_var) {
  summary <- data %>%
    dplyr::group_by(!!rlang::sym(cluster_var)) %>%
    dplyr::summarise(
      Avg_Age = mean(Age, na.rm=TRUE),
      SD_Age = sd(Age, na.rm=TRUE),
      Avg_Income = mean(Annual.Income..k.., na.rm=TRUE),
      SD_Income = sd(Annual.Income..k.., na.rm=TRUE),
      Avg_Spending = mean(Spending.Score..1.100., na.rm=TRUE),
      SD_Spending = sd(Spending.Score..1.100., na.rm=TRUE),
      Avg_Income_to_Age = mean(Income_to_Age, na.rm=TRUE),
      Avg_Spending_to_Income = mean(Spending_to_Income, na.rm=TRUE),
      Count = dplyr::n()
    )
  return(summary)
}

segment_app <- function(customer_data, pca_data, cluster_methods) {
  ui <- fluidPage(
    titlePanel("Mall Customer Segmentation Dashboard"),
    sidebarLayout(
      sidebarPanel(
        selectInput("cluster_method", "Clustering method", cluster_methods),
        selectInput("group_var", "Group by", c("None", "Gender", "Age_Group")),
        selectInput("group_value", "Show customers in", "All"),
        tags$div(role = "status", textOutput("coverage")),
        downloadButton("export", "Download filtered summary")
      ),
      mainPanel(plotlyOutput("pca_plot"), DTOutput("cluster_summary"))
    )
  )

  server <- function(input, output, session) {
    observeEvent(input$group_var, {
      group <- input$group_var
      values <- if (group == "None") character() else
        sort(unique(as.character(customer_data[[group]])))
      updateSelectInput(session, "group_value", choices = c("All", values), selected = "All")
    })

    rows <- reactive({
      req(input$group_var, input$group_value)
      cohort_rows(customer_data, pca_data, input$group_var, input$group_value)
    })
    output$coverage <- renderText({
      sprintf("Showing %d of %d customers", length(rows()), nrow(customer_data))
    })
    selected <- reactive({
      validate(need(length(rows()) > 0, "No matching customers. Choose All."))
      req(input$cluster_method %in% cluster_methods)
      rows()
    })
    report <- reactive({
      profile_clusters(customer_data[selected(), , drop = FALSE], input$cluster_method)
    })
    output$pca_plot <- renderPlotly({
      points <- pca_data[selected(), , drop = FALSE]
      points$segment <- factor(customer_data[[input$cluster_method]][selected()])
      plot_ly(points, x = ~PC1, y = ~PC2, color = ~segment,
              type = "scatter", mode = "markers") %>%
        plotly::layout(title = paste(input$cluster_method, "Clustering (PCA)"))
    })
    output$cluster_summary <- renderDT({
      DT::datatable(report(), rownames = FALSE, options = list(scrollX = TRUE))
    })
    output$export <- downloadHandler(
      filename = function() paste0(input$cluster_method, "-summary.csv"),
      content = function(path) write.csv(report(), path, row.names = FALSE)
    )
  }
  shinyApp(ui, server)
}
