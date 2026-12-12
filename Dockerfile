FROM rocker/tidyverse:4.4.1
WORKDIR /app
COPY requirements.txt .
RUN xargs install2.r --error --skipinstalled < requirements.txt
COPY . .
CMD ["bash"]/
