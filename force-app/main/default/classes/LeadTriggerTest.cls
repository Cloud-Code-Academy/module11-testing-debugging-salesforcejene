/**
 * This class contains unit tests for validating the behavior of Apex classes
 * and triggers.
 *
 * Unit tests are class methods that verify whether a particular piece
 * of code is working properly. Unit test methods take no arguments,
 * commit no data to the database, and are flagged with the testMethod
 * keyword in the method definition.
 *
 * All test methods in an org are executed whenever Apex code is deployed
 * to a production org to confirm correctness, ensure code
 * coverage, and prevent regressions. All Apex classes are
 * required to have at least 75% code coverage in order to be deployed
 * to a production org. In addition, all triggers must have some code coverage.
 * 
 * The @isTest class annotation indicates this class only contains test
 * methods. Classes defined with the @isTest annotation do not count against
 * the org size limit for all Apex scripts.
 *
 * See the Apex Language Reference for more information about Testing and Code Coverage.
 */
@IsTest
private class LeadTriggerTest {

    @TestSetup
    static void testDataSetup(){
    //this method includes some test data for speed when testing later.
    Account testAcct =          new Account (Name = 'Test Account');
    insert testAcct;

    Contact matchCon =          new Contact (FirstName = 'Sample',
                                    LastName       = 'Clean Contact',
                                    Email          = '1@abcinc.com',
                                    AccountId      = testAcct.Id);

    Contact dupeCon =           new Contact (FirstName = 'Dupe',
                                    LastName       = 'Jane Lead',
                                    Email          = '2@abcinc.com');

    Contact olderCon =          new Contact (FirstName = 'Older',
                                    LastName = 'Contact',
                                    Email    = '2@abcinc.com');

    insert new List<Contact>{matchCon, dupeCon, olderCon};

    Lead messyLead =            new Lead(FirstName = 'Joe', 
                                    LastName       = 'Messy', 
                                    Title          = 'Software Engineer',
                                    Company        = 'ABC Inc.',
                                    Email          = '1@abcinc.com',
                                    LeadSource     = 'Phone Inquiry',
                                    Industry       = 'Technology');

    Lead messierNoTitleLead =   new Lead(FirstName = 'Bill', 
                                    LastName       = 'Messier', 
                                    Title          = '',
                                    Company        = 'ABC Inc.',
                                    Email          = '',
                                    LeadSource     = null);

    Lead cleanLead =            new Lead(FirstName = 'Jane', 
                                    LastName       = 'Clean', 
                                    Title          = 'Head Travel Officer',
                                    Company        = 'ABC Inc.',
                                    Email          = '2@abcinc.com',
                                    LeadSource     = 'Web',
                                    Phone          = '2125551000',
                                    Industry       = 'Technology');
                                    

    Lead trickyMgrLead =        new Lead(FirstName = 'Jeff', 
                                    LastName       = 'Tricky', 
                                    Title          = 'Head Manager',
                                    Company        = 'ABC Inc.',
                                    LeadSource     = 'Web',
                                    Phone          = '2125551001',
                                    Email          = '3@abcinc.com');

    Lead asstLead =             new Lead(FirstName = 'Walt', 
                                    LastName       = 'Asst', 
                                    Title          = 'jr.',
                                    Company        = 'ABC Inc.',
                                    LeadSource     = 'Web',
                                    Email          = '4@abcinc.com');
    
    List<Lead> sampleLeads = new List<Lead>{ messyLead, messierNoTitleLead, cleanLead, trickyMgrLead, asstLead};    
    insert sampleLeads;    
}
    
    @IsTest
    static void testTitleNormalization(){            
    
        //re-query and map the results
        Map<String, Lead> resultsMap = new Map<String, Lead>();
        
        For(Lead ld : [SELECT Id, LastName, Title FROM Lead]){
            resultsMap.put(ld.LastName, ld);
        }

        //Define expectations
        Map<String, String> expectedTitles = new Map<String, String>{
            'Clean' => 'Executive',
            'Messy' => 'Software Engineer',
            'Messier' => null,
            'Tricky' => 'Manager',
            'Asst' => 'Assistant'
        };
        //Loop through assertions for scalability
        for(String lastName : expectedTitles.keySet()){
            Assert.areEqual(expectedTitles.get(lastName), resultsMap.get(lastName).Title, 
            'Title mismatch for Lead: ' + lastName);
        }
    }

    @IsTest
    static void testLeadScoring(){
        // Define baseline scenarios.
        Map<String, Lead> leadsMap = new Map<String, Lead>();
        For (Lead lead : [SELECT Id, LastName, Lead_Score__c FROM Lead]){
            leadsMap.put(lead.LastName, lead);
        }
        //Score results
        Map<String, Integer> expectedScoresMap = new Map<String, Integer>{
            'Messier' => 0,
            'Asst'  => 3,
            'Tricky' => 8,
            'Messy' => 10,
            'Clean' => 18
        };
        //Verify assertions
        for (String lastName : expectedScoresMap.keySet()){            
            Assert.areEqual(expectedScoresMap.get(lastName), leadsMap.get(lastName).Lead_Score__c, 'Score mismatch for lead: ' + lastName);
        }
    }

    @IsTest
    static void testLeadAutoConvertSingleMatch(){
        //insert fresh Account
        Account brandNewAcct = new Account(Name = 'Brand New Test');
        insert brandNewAcct;

        //Add new contact
        Contact brandNewContact = new Contact(
            FirstName = 'Brand New',
            LastName = 'Contact',
            Email = 'brandnew@abcinc.com',
            AccountId = brandNewAcct.Id
        );
        insert brandNewContact;

        //insert new lead for cleanliness
        Lead cleanLead = new Lead(
            FirstName  = 'Jane', 
            LastName   = 'Clean', 
            Email      = 'brandnew@abcinc.com',
            Company    = 'Brand New Test',
            Status     = 'Qualified'
        );

        Test.startTest();
        insert cleanLead;
        Test.stopTest();

        // Query the Lead
        Lead singleMatch = [
            SELECT Id, IsConverted, ConvertedAccountId, ConvertedContactId
            FROM Lead
            WHERE Id = :cleanLead.Id
            LIMIT 1
            ];

        Assert.isTrue(singleMatch.IsConverted, 'Should have converted');
        Assert.isNotNull(singleMatch.ConvertedAccountId, 'The lead should be linked to an Account');
        Assert.isNotNull(singleMatch.ConvertedContactId, 'The lead should be linked to a Contact');
    }
    
    @IsTest
    static void testLeadAutoConvertDuplicateContacts(){
        //add fresh test Account
        Account duplicateTestAcct = new Account(Name = 'Duplicate Test Account');
        insert duplicateTestAcct;

        // Inserting two brand new contacts sharing the same unique email
        Contact firstDupe = new Contact(
            FirstName = 'First',
            LastName  = 'Dupe',
            Email     = 'double-dupe@test.com',
            AccountId = duplicateTestAcct.Id
        );

        Contact secondDupe = new Contact(
            FirstName = 'Second',
            LastName  = 'Dupe',
            Email     = 'double-dupe@test.com',
            AccountId = duplicateTestAcct.Id
        );
        insert new List<Contact>{firstDupe, secondDupe};

        Lead testLead = new Lead(
            FirstName = 'Copy', 
            LastName  = 'Kat', 
            Email     = 'double-dupe@test.com',
            Company   = 'Duplicate Test Account',
            Status    = 'Qualified'
        );
        Test.startTest();
        insert testLead;
        Test.stopTest();

        //query the lead;
        Lead dupeLeadResults = [
            SELECT IsConverted, ConvertedContactId
            FROM Lead
            WHERE Id = :testLead.Id
            LIMIT 1
        ];
        //Verify results
        Assert.isFalse(dupeLeadResults.IsConverted, 'The lead should NOT be converted when multiple duplicates exist');
        Assert.isNull(dupeLeadResults.ConvertedContactId, 'The converted lead must be attached to a contact');
    }

    @IsTest
    static void testLeadAutoConvertNoMatch(){

        //setup lead not in database, isolating for simplicity.
        Lead loneLead = new Lead(FirstName = 'No',
                                LastName = 'Match',
                                Email = 'no@nothing.com',
                                Company = 'Nothing Test');
        
        //start
        test.startTest();
        insert loneLead;
        test.stopTest();
                
        //Verify
        Lead leadResult = [SELECT Id, IsConverted, ConvertedContactId
                            FROM Lead
                            WHERE Id = :loneLead.Id
                            ];
        //assertions, lead should not be converted, there is no match
        Assert.isFalse(leadResult.IsConverted, 'Lead should not be converted when there is no match found');
        Assert.isNull(leadResult.ConvertedContactId, 'Converted Contact Id should be null');
    }
}