/* eslint-disable no-console */
export const handler = async (event: Record<string, unknown>) => {
  console.log("Received event:", event);
  return {
    statusCode: 200,
    body: "Event logged",
  };
};
