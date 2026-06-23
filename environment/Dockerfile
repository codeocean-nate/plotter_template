# hash:sha256:plotter-template-v1
ARG REGISTRY_HOST
FROM $REGISTRY_HOST/codeocean/bioconductor-320:RELEASE_3_20_NoGPU

ARG DEBIAN_FRONTEND=noninteractive
ARG GIT_ASKPASS
COPY git-ask-pass /

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential=12.10ubuntu1 \
        libcairo2-dev=1.18.0-3build1 \
        libcurl4-openssl-dev=8.5.0-2ubuntu10.9 \
        libjpeg-dev=8c-2ubuntu11 \
        libpng-dev=1.6.43-5ubuntu0.6 \
        libssl-dev=3.0.13-0ubuntu3.9 \
        libxml2-dev=2.9.14+dfsg-1.3ubuntu3.7 \
        shiny-server=1.5.20.1002-2build1 \
        zlib1g-dev=1:1.3.dfsg-3.1ubuntu2.1 \
    && rm -rf /var/lib/apt/lists/*

# Use Posit Package Manager for binary R packages (faster installs on Ubuntu jammy)
RUN Rscript -e 'options(repos = c(CRAN = "https://packagemanager.posit.co/cran/__linux__/jammy/latest"), HTTPUserAgent = sprintf("R/%s R (%s)", getRversion(), paste(getRversion(), R.version$platform, R.version$arch, R.version$os))); install.packages(c("shiny", "shinydashboard", "shinyjs", "DT", "plotly", "dplyr", "jsonlite", "httr"))'
