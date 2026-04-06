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
@isTest
private class LeadTriggerTest {

    @TestSetup
    static void dataSetup(){
        //this method includes some test data for speed when testing later.

    // Initialize your leads as you did before...
    Lead messyLead = new Lead(FirstName='Joe', LastName='Messy', Title='Software Engineer', Company='ABC Inc.', Email='1@abcinc.com');
    Lead messierNoTitleLead = new Lead(FirstName='Bill', LastName='Messier', Title='', Company='ABC Inc.', Email='1.1@abcinc.com');
    Lead cleanLead = new Lead(FirstName='Jane', LastName='Clean', Title='Head Travel Officer', Company='ABC Inc.', Email='2@abcinc.com');
    Lead trickyMgrLead = new Lead(FirstName='Jeff', LastName='Tricky', Title='Head Manager', Company='ABC Inc.', Email='3@abcinc.com');
    Lead asstLead = new Lead(FirstName='Walt', LastName='Asst', Title='jr.', Company='ABC Inc.', Email='4@abcinc.com');

    // THE ONE-LINER:
    List<Lead> sampleLeads = new List<Lead>{ messyLead, messierNoTitleLead, cleanLead, trickyMgrLead, asstLead };
    
    insert sampleLeads;
}
        
       
       /* 
       List<Lead> sampleLeads = new List<Lead>();
       lead messyLead = new Lead(FirstName ='Joe', 
                                LastName ='Messy', 
                                Title ='Software Engineer',
                                Company = 'ABC Inc.',
                                Email = '1@abcinc.com');

        Lead messierNoTitleLead = new Lead(FirstName = 'Bill', 
                                    LastName = 'Messier', 
                                    Title = '',
                                    Company = 'ABC Inc.',
                                    Email = '1@abcinc.com');

        Lead cleanLead = new Lead(FirstName = 'Jane', 
                                LastName = 'Clean', 
                                Title = 'Head Travel Officer',
                                Company = 'ABC Inc.',
                                Email = '2@abcinc.com');

        Lead trickyMgrLead = new Lead(FirstName = 'Jeff', 
                                LastName = 'Tricky', 
                                Title = 'Head Manager',
                                Company = 'ABC Inc.',
                                Email = '3@abcinc.com');

        Lead asstLead = new Lead(FirstName = 'Walt', 
                                LastName = 'Asst', 
                                Title = 'jr.',
                                Company = 'ABC Inc.',
                                Email = '4@abcinc.com');
                                
                                
        sampleLeads.add(cleanLead);
        sampleLeads.add(messyLead);
        sampleLeads.add(messierNoTitleLead);
        sampleLeads.add(trickyMgrLead);
        sampleLeads.add(asstLead); 
        
        insert sampleLeads;*/


    
    @isTest
    static void testTitleNormalization(){        

        test.startTest();        
        LeadTriggerHandler.handleTitleNormalization();
        test.stopTest();

        //re-query then verify asserts
        List<Lead> verifyLeads = [SELECT  Id, FirstName, LastName, Company, Title FROM Lead];

        for(Lead lead : verifyLeads){
            if(lead.LastName == 'Clean'){
                System.assertEquals('Executive', lead.Title, 'The Lead is not an Executive');
            } else if  (lead.LastName == 'Messy'){
                System.assertEquals('Software Engineer', Lead.Title, 'The Lead Title should not be blank');
                }                
            else if (Lead.LastName == 'Messier') {
                System.assertEquals('', '', 'The Lead has a blank Title' );
            } 
        }
    }

    @isTest
    static void testLeadScoring(){
        System.debug('See something');
        System.assertEquals('see that', 'actual', 'Hello user');
    }

    @isTest
    static void test_LeadAutoConvert_SingleMatch(){
        System.debug('Say something');
        System.assertEquals('see that', 'actual', 'Hello user');
    }
 
    @isTest
    static void test_LeadAutoConvert_DuplicateContacts(){
        System.debug('Do something');
        System.assertEquals('see that', 'actual', 'Hello user');
    }

    @isTest
    static void testLeadAutoConvert_NoMatch(){
        System.assertEquals('see that', 'actual', 'Hello user');
    }
}