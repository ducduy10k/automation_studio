// Sample Groovy test script for Automation Studio

import com.automationstudio.groovy.model.FailureHandling
import com.automationstudio.groovy.webui.WebUI
import static com.automationstudio.groovy.ObjectRepository.findTestObject

log.info("Starting sample web search test")
log.info("Base URL: ${vars.baseUrl}")

WebUI.openBrowser(vars.baseUrl, true)
WebUI.setText(findTestObject('Web/Search Input'), vars.searchTerm)
WebUI.click(findTestObject('Web/Search Button'))

def present = WebUI.verifyElementPresent(findTestObject('Web/Search Input'), 5)
log.info("Search input present: ${present}")

WebUI.closeBrowser()
log.success("Sample test completed")
