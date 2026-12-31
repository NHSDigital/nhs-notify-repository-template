import { handler } from "..";

it("logs the event and returns 200", async () => {
  expect(await handler({ message: "example" })).toEqual({
    statusCode: 200,
    body: "Event logged",
  });
});
