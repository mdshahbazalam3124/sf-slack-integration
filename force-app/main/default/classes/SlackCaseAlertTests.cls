@IsTest
private class SlackCaseAlertTests {
    private class CapturingMock implements HttpCalloutMock {
        public static HttpRequest lastRequest;
        public HTTPResponse respond(HTTPRequest req) {
            lastRequest = req;
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('ok');
            return res;
        }
    }

    @IsTest static void testCreateHighPriority() {
        // Org-level default settings
        Slack_Settings__c cfg = new Slack_Settings__c(
            SetupOwnerId = UserInfo.getOrganizationId(),
            Webhook_Path__c = '/services/T000/B000/XXX',
            Enable_Case_High_Priority_Alerts__c = true
        );
        insert cfg;

        Test.setMock(HttpCalloutMock.class, new CapturingMock());
        Case c = new Case(Subject = 'Test', Priority = 'High', Status = 'New', Origin = 'Phone');

        Test.startTest();
        insert c;
        Test.stopTest();

        System.assertNotEquals(null, CapturingMock.lastRequest, 'Expected a callout');
        System.assert(CapturingMock.lastRequest.getEndpoint().contains('/services/T000/B000/XXX'));
        System.assertEquals('POST', CapturingMock.lastRequest.getMethod());
        System.assert(CapturingMock.lastRequest.getBody().contains('High-priority'));
    }

    @IsTest static void testUpdateToHighPriority() {
        Slack_Settings__c cfg = new Slack_Settings__c(
            SetupOwnerId = UserInfo.getOrganizationId(),
            Webhook_Path__c = '/services/T000/B000/YYY',
            Enable_Case_High_Priority_Alerts__c = true
        );
        insert cfg;

        Test.setMock(HttpCalloutMock.class, new CapturingMock());

        Case c = new Case(Subject = 'Test2', Priority = 'Medium', Status = 'New', Origin = 'Phone');
        insert c;

        Test.startTest();
        c.Priority = 'High';
        update c;
        Test.stopTest();

        System.assertNotEquals(null, CapturingMock.lastRequest, 'Expected a callout on transition to High');
    }

    @IsTest static void testNonHighDoesNotAlert() {
        Slack_Settings__c cfg = new Slack_Settings__c(
            SetupOwnerId = UserInfo.getOrganizationId(),
            Webhook_Path__c = '/services/T000/B000/ZZZ',
            Enable_Case_High_Priority_Alerts__c = true
        );
        insert cfg;

        Test.setMock(HttpCalloutMock.class, new CapturingMock());

        Case c = new Case(Subject = 'Test3', Priority = 'Low', Status = 'New', Origin = 'Phone');

        Test.startTest();
        insert c;
        Test.stopTest();

        System.assertEquals(null, CapturingMock.lastRequest, 'Should not callout when not High');
    }
}