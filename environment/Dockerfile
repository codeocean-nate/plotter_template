# hash:sha256:9eafab0b9e1bf7be2d4f3f6a643819de01ff69b60130f37840cf76b4dee36155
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
