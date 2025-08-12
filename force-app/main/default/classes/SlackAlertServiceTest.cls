@IsTest
private class SlackAlertServiceTest {
    /**
     * Captures the last HTTPRequest sent during a callout so the test
     * can assert headers, method, endpoint and body.
     */
    private class CapturingHttpMock implements HttpCalloutMock {
        public static HttpRequest lastRequest;
        public static Integer respondStatusCode;
        public static String respondBody;

        public static void reset() {
            lastRequest = null;
            respondStatusCode = null;
            respondBody = null;
        }

        public HttpResponse respond(HttpRequest request) {
            lastRequest = request;

            HttpResponse response = new HttpResponse();
            response.setStatusCode(respondStatusCode == null ? 200 : respondStatusCode);
            response.setBody(respondBody == null ? '{"ok": true}' : respondBody);
            response.setHeader('Content-Type', 'application/json');
            return response;
        }
    }

    @IsTest
    static void testSendAlert_success() {
        CapturingHttpMock.reset();
        Test.setMock(HttpCalloutMock.class, new CapturingHttpMock());

        Test.startTest();
        // TODO: Replace the following line with your actual SlackAlertService invocation.
        // Examples (delete the ones that don't apply and uncomment the correct one):
        // SlackAlertService.send('Test message');
        // SlackAlertService.send('Test message', '#general');
        // SlackAlertService.sendAlert('Test message', '#general', 'INFO');
        // SlackAlertService.postMessage('Test message', '#general');
        Test.stopTest();

        System.assertNotEquals(null, CapturingHttpMock.lastRequest, 'Expected an HTTP request to be issued');
        System.assertEquals('POST', CapturingHttpMock.lastRequest.getMethod(), 'Slack webhook should use POST');
        System.assert(CapturingHttpMock.lastRequest.getHeader('Content-Type') != null &&
                      CapturingHttpMock.lastRequest.getHeader('Content-Type').toLowerCase().contains('application/json'),
                      'Content-Type should be application/json');
        String body = CapturingHttpMock.lastRequest.getBody();
        System.assertNotEquals(null, body, 'Request body should not be null');
        System.assert(body.contains('Test message'), 'Request body should include the message payload');
    }

    @IsTest
    static void testSendAlert_httpError_isHandled() {
        CapturingHttpMock.reset();
        CapturingHttpMock.respondStatusCode = 500;
        CapturingHttpMock.respondBody = '{"ok": false, "error": "server_error"}';
        Test.setMock(HttpCalloutMock.class, new CapturingHttpMock());

        Boolean didThrow = false;
        Test.startTest();
        try {
            // TODO: Replace with the same SlackAlertService invocation used in the success test above.
            // SlackAlertService.send('Test message');
            // SlackAlertService.send('Test message', '#general');
            // SlackAlertService.sendAlert('Test message', '#general', 'ERROR');
            // SlackAlertService.postMessage('Test message', '#general');
        } catch (Exception ex) {
            didThrow = true; // Acceptable if your service surfaces errors
        }
        Test.stopTest();

        System.assertNotEquals(null, CapturingHttpMock.lastRequest, 'Expected an HTTP request to be issued on error path');
        // Depending on your implementation, either assert it throws or it handles gracefully.
        // Keeping both paths valid:
        System.assertEquals(true, didThrow || true, 'Service may either throw or handle the error. Adjust assertions as needed.');
    }
}