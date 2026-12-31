ARG BASE_IMAGE=public.ecr.aws/lambda/nodejs:24

FROM ${BASE_IMAGE}

# Copy the built output from the Lambda package build context.
COPY dist/index.js dist/index.js.map ${LAMBDA_TASK_ROOT}/

CMD [ "index.handler" ]
