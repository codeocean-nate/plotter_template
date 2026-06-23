# hash:sha256:8462c599cb39d1f68817744fa1de4ba481f052736dd07d43adac164108764027
ARG REGISTRY_HOST
FROM $REGISTRY_HOST/codeocean/py-r:python3.12.4-R4.3.3-JupyterLab4.2.4-RStudiorstudio-server-2024.04.2-764-ubuntu22.04

ARG DEBIAN_FRONTEND=noninteractive
ARG GIT_ASKPASS
COPY git-ask-pass /

RUN apt-key adv --keyserver hkp://keyserver.ubuntu.com:80 --recv-keys \
        0xAD2323F17326AE31401037733E05EBFF05441C52 \
    && apt-get update \
    && apt-get install -y --no-install-recommends software-properties-common \
    && add-apt-repository -y 'deb http://deb.codeocean.com/shiny-server-trusty/ ubuntu main' \
    && apt-get purge -y --autoremove software-properties-common \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        pandoc=2.9.2.1-3ubuntu2 \
        shiny-server=1.5.12.933 \
    && rm -rf /var/lib/apt/lists/*

RUN Rscript -e 'remotes::install_version("shiny", "1.14.0")' \
    && Rscript -e 'remotes::install_version("shinydashboard", "0.7.3")' \
    && Rscript -e 'remotes::install_version("shinyjs", "2.1.1")' \
    && Rscript -e 'remotes::install_version("DT", "0.34.0")' \
    && Rscript -e 'remotes::install_version("plotly", "4.12.0")' \
    && Rscript -e 'remotes::install_version("dplyr", "1.2.1")' \
    && Rscript -e 'remotes::install_version("jsonlite", "2.0.0")' \
    && Rscript -e 'remotes::install_version("httr", "1.4.8")'

COPY postInstall /
RUN --mount=type=secret,id=secrets . /run/secrets/secrets \
    && /postInstall
