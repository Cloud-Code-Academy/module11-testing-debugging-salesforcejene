/*
 * The `LeadTriggerHandler` class contains methods designed to handle various business requirements around
 * the Lead object in Salesforce. This includes functionality like normalizing the title field of a lead, 
 * automatically scoring leads based on certain criteria, and auto-converting leads when certain conditions are met.
 * - Create a test class for `LeadTriggerHandler` to ensure all methods work as expected.
 * - Update the LeadTrigger class to call the `LeadTriggerHandler` methods as needed.
 *
 * Students should note:
 * - This class may contain intentional errors that need to be fixed for proper functionality.
 * - Create a corresponding test class for `LeadTriggerHandler` to ensure all methods work as expected.
 *   Both positive and negative test cases should be considered.
 *
 * Documentation on Lead conversion and Test Classes can be found here:
 * https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_dml_convertLead.htm
 * https://developer.salesforce.com/docs/atlas.en-us.apexref.meta/apexref/apex_methods_system_test.htm
 */
public with sharing class LeadTriggerHandler {
	/* 
	 * Question 1
	 * Requirement Lead Title Normalization - handleTitleNormalization
	 * Occasionally, users input titles in a variety of ways. Streamline these titles for consistency:
	 *
	 * Criteria:
	 * - If the title contains terms such as 'vp', 'v.p.', or 'vice president',
	 *   change the title to 'Vice President'.
	 * - If the title contains terms like 'mgr', 'manage', or 'head of department',
	 *   change the title to 'Manager'.
	 * - Should the title include words like 'exec', 'chief', or 'head',
	 *   change the title to 'Executive'.
	 * - If the title contains terms like 'assist', 'deputy', or 'jr',
	 *   change the title to 'Assistant'.
	 */
	public static void handleTitleNormalization(List<Lead> leadsToNormalize) {
		for (Lead ld : leadsToNormalize) {
			if(String.isBlank(ld.Title)){
				continue;
			}

			String titleLowerCase = ld.Title.toLowerCase();

			//Check for most specific first
			if (titleLowerCase.contains('head of department') || titleLowerCase.contains('mgr') || titleLowerCase.contains('manage')){
				ld.Title = 'Manager';
			} else if (titleLowerCase.contains('vp') || titleLowerCase.contains('v.p.') || titleLowerCase.contains('vice president')){
				ld.Title = 'Vice President';
			} else if (titleLowerCase.contains('assist') || titleLowerCase.contains('deputy') || titleLowerCase.contains('jr')){				
				ld.Title = 'Assistant';
			} else if (titleLowerCase.contains('exec') || titleLowerCase.contains('chief') || titleLowerCase.contains('head')){	
				ld.Title = 'Executive';
			}
		} 	
		//future refactor:
		//Map<String, String> keywordToTitleMap = new Map<String, String>{}
	}

	

	/* 
	 * Question 2
	 * Requirement Auto Lead Scoring - handleAutoLeadScoring
	 * Implement logic to automatically assign scores to leads based on specific criteria.
	 * 18 should be highest possible score a lead can have.
	 *
	 * Criteria:
	 * - If the lead source is from the website and an email exists, increment score by 3 points.
	 * - If the lead provides a phone number, increment score by 5 points.
	 * - If the lead belongs to the 'Technology' industry, increment score by another 10 points.
	 */
	public static void handleAutoLeadScoring(List<Lead> leadsToScore) {
		for (Lead ld : leadsToScore) {
			Integer score = 0;

			// Check and add points based on the specified conditions
			if (ld.LeadSource == 'Web' && String.isNotBlank(ld.Email)) {
				score += 3;
			}

			if (String.isNotBlank(ld.Phone)) {
				score += 5;
			}

			if (ld.Industry == 'Technology') {
				score += 10;
			}

			ld.Lead_Score__c = score; // Set the computed score back to the lead
		}
	}

	/* 
	 * Question 3
	 * Requirement Automatic Lead Conversion Based on Email Match - handleLeadAutoConvert
	 * Whenever a new Lead is created or an existing Lead's email address is updated,
	 * check for a matching Contact based on the email address. If a single matching
	 * Contact is identified, auto-convert the Lead.
	 * Use the Salesforce report Converted Lead to verify that the Lead was converted to the correct Contact.
	 *
	 * Criteria:
	 * - Monitor the "Email" field on the Lead object for creation or updates.
	 * - On Lead creation or email update, search the Contact object for records with the
	 *   same email address.
	 * - If a single matching Contact is identified:
	 *     - Auto-convert the Lead.
	 *     - Merge the Lead details with the existing Contact, ensuring that crucial
	 *       Contact information is preserved.
	 * - If multiple Contacts with the same email are found or no match is identified,
	 *   leave the Lead unconverted.
	 * 
	 * Hint: 
	 * - One of the errors is recursion related. Check if the lead is already converted or check if the email has changed/is null
	 * - One of the errors is map related. Make sure you are using the correct contact map key
	 */
	public static void handleLeadAutoConvert(List<Lead> leads) {
		//Step 1: Gather all lead emails
		Map<String, Lead> leadsToConvertByEmailMap = new Map<String, Lead>();
		for (Lead ld : leads){			
			if (String.isNotBlank(ld.Email) && !ld.IsConverted){
				leadsToConvertByEmailMap.put(ld.Email.toLowerCase(), ld);
			}
		}
	
		//Step 2 - Query existing Contacts and map them by email
		Map<String, Contact> uniquExistingContactsByEmail = new Map<String, Contact>();
		Set<String> duplicateEmails = new Set<String>(); 

		for (Contact foundContact : [SELECT Id, Email, AccountId
									FROM Contact
									WHERE Email IN :leadsToConvertByEmailMap.keySet()
									WITH USER_MODE
									ORDER BY LastModifiedDate DESC
									]) {

			String email = foundContact.Email.toLowerCase();
			if(duplicateEmails.contains(email)) {
				continue;
			}
			if(!uniquExistingContactsByEmail.containsKey(email)){
				uniquExistingContactsByEmail.put(email, foundContact);
			} else {
				// If we found another contact with the same email, we don't auto-convert.
				// So we remove the email from the map.
				uniquExistingContactsByEmail.remove(email);
				duplicateEmails.add(email);
			}
		}

		// Step 3: Auto-convert leads
		List<Database.LeadConvert> leadConverts = new List<Database.LeadConvert>();
		LeadStatus convertStatus = [
							SELECT Id, MasterLabel 
							FROM LeadStatus 
							WHERE IsConverted = TRUE 
							WITH USER_MODE LIMIT 1];

		for (Lead ld : leads){
			String leadEmail = (ld.email != null) ? ld.email.toLowerCase() : null; //safety gate here to prevent a null pointer exception 

			if(uniquExistingContactsByEmail.containsKey(leadEmail)){
				Database.LeadConvert lc = new Database.LeadConvert();
				lc.setLeadId(ld.Id);
				lc.setContactId(uniquExistingContactsByEmail.get(leadEmail).Id); // Use existing Contact Id
				lc.setAccountId(uniquExistingContactsByEmail.get(leadEmail).AccountId); // Use existing Account Id
				lc.setDoNotCreateOpportunity(true); // Don't add an opportunity 
				lc.setConvertedStatus(convertStatus.MasterLabel); // Set the converted status
				leadConverts.add(lc);
			}
		}

		if (!leadConverts.isEmpty()) {
			List<Database.LeadConvertResult> lcrs = Database.convertLead(leadConverts);
		}
	}
}