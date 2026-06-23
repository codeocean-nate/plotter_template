# hash:sha256:7018b88d53c89c4e94f6edea208a2c0f219b2063441239d2e8809df103f19072
ARG REGISTRY_HOST
FROM $REGISTRY_HOST/codeocean/py-r:python3.12.4-R4.3.3-JupyterLab4.2.4-RStudiorstudio-server-2024.04.2-764-ubuntu22.04

ARG DEBIAN_FRONTEND=noninteractive
ARG GIT_ASKPASS
COPY git-ask-pass /

RUN Rscript -e 'remotes::install_version("shiny")' \
    && Rscript -e 'remotes::install_version("shinydashboard")' \
    && Rscript -e 'remotes::install_version("shinyjs")' \
    && Rscript -e 'remotes::install_version("DT")' \
    && Rscript -e 'remotes::install_version("plotly")' \
    && Rscript -e 'remotes::install_version("dplyr")' \
    && Rscript -e 'remotes::install_version("jsonlite")' \
    && Rscript -e 'remotes::install_version("httr")'

RUN Rscript -e 'options(warn=2); install.packages("BiocManager")'
RUN Rscript -e 'options(warn=2); BiocManager::install(c( \
        "Matrix" \
    ))' # Original versions: latest
