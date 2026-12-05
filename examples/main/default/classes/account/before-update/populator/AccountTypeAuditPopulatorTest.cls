@IsTest(IsParallel=true testFor='ApexClass:AccountTypeAuditPopulator')
private class AccountTypeAuditPopulatorTest {
    @IsTest
    static void populateOnBeforeUpdateWithChangedType() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', Type = 'Customer - Direct');
        Account oldAcme = new Account(Name = 'Acme', Type = 'Prospect');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountTypeAuditPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountTypeAuditPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Type Prospect -> Customer - Direct by ' + UserInfo.getName(), newAcme.Description.substringAfter(' - '), 'The type change should be stamped.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithBlankPreviousType() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', Type = 'Prospect');
        Account oldAcme = new Account(Name = 'Acme');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountTypeAuditPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountTypeAuditPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Type none -> Prospect by ' + UserInfo.getName(), newAcme.Description.substringAfter(' - '), 'The blank type should be stamped as none.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithClearedType() {
        // Setup
        Account newAcme = new Account(Name = 'Acme');
        Account oldAcme = new Account(Name = 'Acme', Type = 'Prospect');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountTypeAuditPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountTypeAuditPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Type Prospect -> none by ' + UserInfo.getName(), newAcme.Description.substringAfter(' - '), 'The blank type should be stamped as none.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithDescription() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', Type = 'Customer - Direct', Description = 'Key account.');
        Account oldAcme = new Account(Name = 'Acme', Type = 'Prospect', Description = 'Key account.');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountTypeAuditPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountTypeAuditPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Key account.', newAcme.Description.substringAfter('\n'), 'The existing description should be kept below the stamp.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithFullDescription() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', Type = 'Customer - Direct', Description = 'x'.repeat(32000));
        Account oldAcme = new Account(Name = 'Acme', Type = 'Prospect', Description = 'x'.repeat(32000));

        TriggerOrchestrator.mock().beforeUpdateFor(AccountTypeAuditPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountTypeAuditPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(32000, newAcme.Description.length(), 'The description should be cut to the field length.');
    }

    @IsTest
    static void populateOnBeforeUpdateWithUnchangedType() {
        // Setup
        Account newAcme = new Account(Name = 'Acme Corp', Type = 'Prospect', Description = 'Key account.');
        Account oldAcme = new Account(Name = 'Acme', Type = 'Prospect', Description = 'Key account.');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountTypeAuditPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountTypeAuditPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual('Key account.', newAcme.Description, 'The description should be kept.');
    }

    @IsTest
    static void maxRunsPerRecordOnBeforeUpdateWhenUpdatedTwice() {
        // Setup
        Account newAcme = new Account(Name = 'Acme', Type = 'Customer - Direct');
        Account oldAcme = new Account(Name = 'Acme', Type = 'Prospect');

        TriggerOrchestrator.mock().beforeUpdateFor(AccountTypeAuditPopulator.class).with(newAcme, oldAcme);

        // Test
        Test.startTest();
        TriggerOrchestrator.runTestFor(new AccountTypeAuditPopulator());
        TriggerOrchestrator.runTestFor(new AccountTypeAuditPopulator());
        Test.stopTest();

        // Verify
        Assert.areEqual(1, newAcme.Description.countMatches('Type Prospect -> Customer - Direct'), 'The type change should be stamped once.');
    }
}
