ARG BASE_IMAGE=public.ecr.aws/lambda/nodejs:24

FROM ${BASE_IMAGE}

# Copy the built output from the build context (docker.sh should have run build.sh already)
COPY dist/index.js dist/index.js.map ${LAMBDA_TASK_ROOT}/

CMD [ "index.handler" ]
