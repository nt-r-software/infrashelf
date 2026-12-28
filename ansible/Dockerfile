ARG BASE_IMAGE=python:3.13-slim
FROM ${BASE_IMAGE}
RUN pip install --no-cache-dir ansible-core==2.22.1
WORKDIR /ansible
COPY . /ansible
