package com.example.lambda;

import com.alibaba.fastjson2.JSON;
import org.assertj.core.api.Assertions;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.testcontainers.containers.GenericContainer;
import org.testcontainers.containers.output.ToStringConsumer;
import org.testcontainers.utility.DockerImageName;
import org.testcontainers.utility.MountableFile;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.file.Path;
import java.util.HashMap;
import java.util.Map;

@SuppressWarnings("unchecked")
public class TestHandlerIntegrationTest {

  private static GenericContainer<?> lambdaRuntime;
  private static ToStringConsumer logConsumer;
  private final static int LAMBDA_PORT = 8080;

  @BeforeAll
  @SuppressWarnings("resource")
  static void setUpAll() {
    logConsumer = new ToStringConsumer();
    lambdaRuntime = new GenericContainer<>(DockerImageName.parse("public.ecr.aws/lambda/provided:al2023"))
      .withCopyFileToContainer(MountableFile.forHostPath(Path.of("build", "layer")), "/var/runtime")
      .withCopyFileToContainer(MountableFile.forClasspathResource("test-handler.sh"), "/var/task/test-handler.sh")
      .withCommand("test-handler.sh")
      .withExposedPorts(8080)
      .withLogConsumer(logConsumer);
    lambdaRuntime.start();
  }

  @AfterAll
  static void tearDown() {
    if (lambdaRuntime != null) {
      lambdaRuntime.stop();
    }
  }

  @BeforeEach
  void setUp() {
    // clear logs
    logConsumer.toUtf8String();
  }

  private String lambdaUrl() {
    return String.format("http://%s:%d/2015-03-31/functions/function/invocations",
      lambdaRuntime.getHost(),
      lambdaRuntime.getMappedPort(LAMBDA_PORT));
  }

  HttpResponse<String> postJson(String payload) throws Exception {
    HttpClient client = HttpClient.newHttpClient();
    HttpRequest request = HttpRequest.newBuilder()
      .uri(URI.create(lambdaUrl()))
      .header("Content-Type", "application/json")
      .POST(HttpRequest.BodyPublishers.ofString(payload))
      .build();
    return client.send(request, HttpResponse.BodyHandlers.ofString());
  }

  @Test
  void testSuccessWithStructuredLogging() throws Exception {
    Map<String, Object> payload = Map.of(
    "scenario", "success",
    "message", "Hello Lambda");
    String payloadJson = JSON.toJSONString(payload);

    HttpResponse<String> response = postJson(payloadJson);
    String responseBody = response.body();

    Map<String, Object> responseMap = JSON.parseObject(responseBody, Map.class);
    Assertions.assertThat(responseMap)
      .containsEntry("statusCode", 200)
      .containsEntry("body", "Success")
      .containsKey("event");

    Map<String, Object> event = (Map<String, Object>) responseMap.get("event");
    Assertions.assertThat(event).containsExactlyInAnyOrderEntriesOf(payload);
  }

  @Test
  void testErrorHandling() throws Exception {
    Map<String, Object> payload = Map.of("scenario", "error");
    String payloadJson = JSON.toJSONString(payload);

    HttpResponse<String> response = postJson(payloadJson);
    String responseBody = response.body();

    Map<String, Object> responseMap = JSON.parseObject(responseBody, Map.class);
    Assertions.assertThat(responseMap)
      .containsEntry("exitCode", 1)
      .containsEntry("errorType", "Handler.ExitError")
      .containsKey("errorMessage");

    String errorMessage = (String) responseMap.get("errorMessage");
    Assertions.assertThat(errorMessage).isEqualTo("Error: Something went wrong in the handler\n");
  }

  @Test
  void testStructuredLoggingDemo() throws Exception {
    Map<String, Object> payload = new HashMap<>();
    payload.put("scenario", "logging");
    String payloadJson = JSON.toJSONString(payload);

    HttpResponse<String> response = postJson(payloadJson);
    String responseBody = response.body();

    Map<String, Object> responseMap = JSON.parseObject(responseBody, Map.class);
    Assertions.assertThat(responseMap)
      .containsEntry("statusCode", 200)
      .containsKey("message");
  }

  @Test
  void testStructuredLoggingOutput() throws Exception {
    Map<String, Object> payload = new HashMap<>();
    payload.put("scenario", "logging");
    String payloadJson = JSON.toJSONString(payload);

    postJson(payloadJson);

    Thread.sleep(500);

    String logs = logConsumer.toUtf8String();

    Assertions.assertThat(logs).contains("\"level\":\"DEBUG\"");
    Assertions.assertThat(logs).contains("\"level\":\"INFO\"");
    Assertions.assertThat(logs).contains("\"level\":\"WARN\"");
    Assertions.assertThat(logs).contains("\"requestId\":");
    Assertions.assertThat(logs).contains("\"timestamp\":");

    Assertions.assertThat(logs).contains("\"_aws\":{");
    Assertions.assertThat(logs).contains("\"CloudWatchMetrics\":");
    Assertions.assertThat(logs).contains("\"LogCount\":4");
    Assertions.assertThat(logs).contains("\"HandlerType\":\"demo\"");
    Assertions.assertThat(logs).contains("\"Namespace\":\"aws-embedded-metrics\"");
  }

  @Test
  void testSuccessScenarioEmitsMetrics() throws Exception {
    Map<String, Object> payload = new HashMap<>();
    payload.put("scenario", "success");
    payload.put("test", "metrics");
    String payloadJson = JSON.toJSONString(payload);

    postJson(payloadJson);

    Thread.sleep(500);

    String logs = logConsumer.toUtf8String();

    Assertions.assertThat(logs).contains("\"ServiceName\":\"TestHandler\"");
    Assertions.assertThat(logs).contains("\"Namespace\":\"TestNamespace\"");
    Assertions.assertThat(logs).contains("\"Invocations\":1");

    Assertions.assertThat(logs).contains("Processing request");
    Assertions.assertThat(logs).contains("\"level\":\"INFO\"");
  }

  @Test
  void testDefaultEchoScenario() throws Exception {
    Map<String, Object> payload = new HashMap<>();
    payload.put("message", "Testing default case");
    payload.put("someOtherField", 12345);
    String payloadJson = JSON.toJSONString(payload);

    HttpResponse<String> response = postJson(payloadJson);

    String responseBody = response.body();

    Map<String, Object> responseMap = JSON.parseObject(responseBody, Map.class);
    Assertions.assertThat(responseMap).containsKeys("statusCode", "event");
    Assertions.assertThat(responseMap.get("statusCode")).isEqualTo(200);

    Map<String, Object> event = (Map<String, Object>) responseMap.get("event");
    Assertions.assertThat(event).containsAllEntriesOf(payload);
  }

  @Test
  void testMultipleSequentialInvocations() throws Exception {
    // First invocation - success with logging
    Map<String, Object> payload1 = new HashMap<>();
    payload1.put("scenario", "success");
    payload1.put("message", "First invocation");
    String payloadJson1 = JSON.toJSONString(payload1);

    HttpResponse<String> response1 = postJson(payloadJson1);
    Map<String, Object> responseMap1 = JSON.parseObject(response1.body(), Map.class);
    Assertions.assertThat(responseMap1.get("statusCode")).isEqualTo(200);

    // Second invocation - default scenario
    Map<String, Object> payload2 = new HashMap<>();
    payload2.put("message", "Second invocation");
    String payloadJson2 = JSON.toJSONString(payload2);

    HttpResponse<String> response2 = postJson(payloadJson2);
    Map<String, Object> responseMap2 = JSON.parseObject(response2.body(), Map.class);
    Assertions.assertThat(responseMap2.get("statusCode")).isEqualTo(200);

    // Third invocation - error
    Map<String, Object> payload3 = new HashMap<>();
    payload3.put("scenario", "error");
    String payloadJson3 = JSON.toJSONString(payload3);

    HttpResponse<String> response3 = postJson(payloadJson3);
    Map<String, Object> responseMap3 = JSON.parseObject(response3.body(), Map.class);
    Assertions.assertThat(responseMap3.get("errorType")).isEqualTo("Handler.ExitError");

    // Fourth invocation - runtime should recover after error
    Map<String, Object> payload4 = new HashMap<>();
    payload4.put("scenario", "logging");
    String payloadJson4 = JSON.toJSONString(payload4);

    HttpResponse<String> response4 = postJson(payloadJson4);
    Map<String, Object> responseMap4 = JSON.parseObject(response4.body(), Map.class);
    Assertions.assertThat(responseMap4.get("statusCode")).isEqualTo(200);
  }
}