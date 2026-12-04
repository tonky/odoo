package replay

// Tests failing upstream at the pinned revision, excluded by `-/<addon>:<Class>[.<method>]`.
// Entries with `os: "darwin"` are applied only on macOS (via `ODOO_DARWIN_EXCLUDE_TAGS` in
// `helpers/odoo-runner.sh`) so Linux CI continues executing them.
#KnownFailure: {
	test:         string & =~"^[A-Za-z_][A-Za-z0-9_]*(\\.test[A-Za-z0-9_]*)?$"
	reason:       string & =~"\\S"
	os:           *"all" | "darwin"
	cross_module: *false | bool
}

_addons: [string]: known_failures: *[] | [...#KnownFailure]

_addons: {
	account: {
		known_failures: [
			{test: "TestAccountEarlyPaymentDiscount.test_invoice_report_without_invoice_date", os: "darwin", reason: "renders the invoice PDF with force_report_rendering: on darwin the env has no wkhtmltopdf (UserError; qtwebkit is Linux-only in nixpkgs), where odoo's other report tests skip"},
			{test: "TestSequenceMixin.test_journal_sequence_format", reason: "[upstream-code, provenance=c9103a6a10/odoo#270582, expiry=next-upstream-pin] sequence_mixin.py len(start_year) typo causes JRNL/2015-16/00003 instead of rolling to JRNL/2016-17/00001 (board 068/070/071)"},
			{test: "TestAccountMoveOutInvoiceOnchanges.test_amount_residual_after_payments_canceled_payment", reason: "[upstream-unverified, provenance=e45d5febaa/odoo#300275, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (in_payment vs paid; board 070/071)"},
			{test: "TestAccountMoveOutInvoiceOnchanges.test_amount_residual_after_payments_mixed_payments", reason: "[upstream-unverified, provenance=e45d5febaa/odoo#300275, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (in_payment vs paid; board 070/071)"},
			{test: "TestAccountMoveOutInvoiceOnchanges.test_amount_residual_after_payments_reconciled_payments", reason: "[upstream-unverified, provenance=e45d5febaa/odoo#300275, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (in_payment vs paid; board 070/071)"},
			{test: "TestAccountMoveOutInvoiceOnchanges.test_amount_residual_after_payments_unreconciled_full_payment", reason: "[upstream-unverified, provenance=e45d5febaa/odoo#300275, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (in_payment vs paid; board 070/071)"},
			{test: "TestAccountMoveOutInvoiceOnchanges.test_amount_residual_after_payments_unreconciled_overpayment", reason: "[upstream-unverified, provenance=e45d5febaa/odoo#300275, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (in_payment vs paid; board 070/071)"},
			{test: "TestAccountMoveOutInvoiceOnchanges.test_amount_residual_after_payments_unreconciled_partial_payment", reason: "[upstream-unverified, provenance=e45d5febaa/odoo#300275, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (in_payment vs paid; board 070/071)"},
			{test: "TestAccountMoveOutInvoiceOnchanges.test_amount_residual_after_payments_unreconciled_partial_payment_other_currency", reason: "[upstream-unverified, provenance=e45d5febaa/odoo#300275, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (in_payment vs paid; board 070/071)"},
			{test: "TestAccountMoveOutInvoiceOnchanges.test_wizard_amount_after_partial_payment_and_early_discount_payment", reason: "[upstream-unverified, provenance=e45d5febaa/odoo#300275, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (in_payment vs paid; board 070/071)"},
			{test: "TestAccountMoveOutInvoiceOnchanges.test_wizard_amount_early_payment_discount", reason: "[upstream-unverified, provenance=e45d5febaa/odoo#300275, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (in_payment vs paid; board 070/071)"},
			{test: "TestKpiProvider", reason: "[upstream-unverified, base=ad6d1d92, expiry=next-upstream-pin] setUpClass calls moves_to_unlink._unlink_or_reverse() on demo bank statement line, blocked by account_bank_statement_line.py:520 _check_allow_unlink (reproduced on clean base ad6d1d92)"},
		]
		known_not_run: [{tests: ["addons/account/tests/test_kpi_provider.py"], reason: "its only class is a user-approved base-reproduced failure (known_failures.cue, base=ad6d1d92, expiry=next-upstream-pin), tagged out"}]
	}
	account_edi_ubl_cii: {
		known_failures: [
			{test: "CiiExportFacturXFR.test_invoice_deferred_dates", reason: "writes deferred_start_date and deferred_end_date on account.move.line, which only enterprise's account_accountant defines (ValueError)"},
			{test: "CiiExportFacturXFR.test_invoice_deferred_dates_with_delivery_date", reason: "writes deferred_start_date and deferred_end_date on account.move.line, which only enterprise's account_accountant defines (ValueError)"},
			{test: "CiiExportFacturXFR.test_invoice_deferred_dates_on_some_lines", reason: "writes deferred_start_date and deferred_end_date on account.move.line, which only enterprise's account_accountant defines (ValueError)"},
			{test: "CiiExportFacturXFR.test_invoice_deferred_dates_on_some_lines_with_delivery_date", reason: "writes deferred_start_date and deferred_end_date on account.move.line, which only enterprise's account_accountant defines (ValueError)"},
			{test: "TestUblImportBis3InvoiceBEAutoGeneratePDF.test_import_invoice_auto_generate_pdf", reason: "renders the invoice PDF with force_report_rendering: on darwin the env has no wkhtmltopdf (UserError; qtwebkit is Linux-only in nixpkgs); kept global until enact supports platform-scoped not_run"},
		]
		not_run: [{tests: ["addons/account_edi_ubl_cii/tests/test_ubl_import_bis3_invoice_be_auto_generate_pdf.py"], reason: "its only test is a known upstream failure on darwin (known_failures.cue), tagged out"}]
	}
	base: {
		known_failures: [
			{test: "TestCommand.test_shell", reason: "spawns odoo-bin shell on an os.openpty() fd whose child side closes before the interactive banner flushes under non-interactive test runner"},
			{test: "TestConfigManager.test_02_config_file", os: "darwin", reason: "hardcodes /tmp paths in expected config dict while macOS realpath resolves /tmp to /private/tmp"},
			{test: "TestConfigManager.test_03_save_default_options", os: "darwin", reason: "compares saved config against save_posix.conf (~/.local/share/Odoo) while macOS platformdirs uses ~/Library/Application Support/Odoo"},
			{test: "TestConfigManager.test_04_odoo16_config_file", os: "darwin", reason: "hardcodes /tmp paths in expected config dict while macOS realpath resolves /tmp to /private/tmp"},
			{test: "TestConfigManager.test_06_cli", os: "darwin", reason: "hardcodes /tmp paths in expected config dict while macOS realpath resolves /tmp to /private/tmp"},
			{test: "TestConfigManager.test_07_environ", os: "darwin", reason: "hardcodes /tmp paths in expected config dict while macOS realpath resolves /tmp to /private/tmp"},
			{test: "TestConfigManager.test_14_addons_path_glob", os: "darwin", reason: "compares unnormalized tempfile.TemporaryDirectory() paths (/tmp) against _normalize()'s realpath (/private/tmp)"},
			{test: "TestConfigManager.test_15_persist_bin_path", os: "darwin", reason: "asserts bin_path = /tmp after _normalize() resolves /tmp to /private/tmp on macOS"},
			{test: "TestIrMailServerSMTPD", reason: "setUpClass calls getaddrinfo(addr, port, family) with type=0, which returns SOCK_DGRAM first on macOS and fails ssl.wrap_socket / SMTP connection setup; kept global until enact supports platform-scoped not_run"},
			{test: "TestReports.test_report_reload_from_attachment", os: "darwin", reason: "renders the report PDF with force_report_rendering: on darwin the env has no wkhtmltopdf (UserError; qtwebkit is Linux-only in nixpkgs)"},
			{test: "TestReportsRendering", os: "darwin", reason: "renders PDFs and builds wkhtmltopdf DPI/zoom arguments against wkhtmltopdf (Linux-only in nixpkgs)"},
			{test: "TestAggregatePdfReports", os: "darwin", reason: "renders the report PDF with force_report_rendering: on darwin the env has no wkhtmltopdf (qtwebkit is Linux-only in nixpkgs)"},
		]
		known_not_run: [{tests: ["odoo/addons/base/tests/test_ir_mail_server_smtpd.py"], reason: "its only class is a known upstream failure on darwin (known_failures.cue), tagged out"}]
	}
	crm: known_failures: [
		{test: "TestLeadAssignPerf.test_assign_perf_no_duplicates", reason: "assertQueryCount: 557 queries, the test expects 552: omits the self.env.user._is_internal() warmup that test_assign_perf_duplicates runs"},
		{test: "TestLeadAssignPerf.test_assign_perf_populated", reason: "assertQueryCount: omits the self.env.user._is_internal() warmup, as above"},
	]
	fleet: known_failures: [
		{test: "TestFleet.test_change_future_driver", reason: "car2.plan_to_change_car stays False after another car's future driver is set"},
	]
	hr_holidays: {
		known_failures: [
			{test: "TestOutOfOfficePerformance.test_leave_im_status_performance_partner_offline", reason: "assertQueryCount: 5 queries, the test expects 4: hr_homeworking (auto_install with hr) reads the user's work location for today in im_status"},
			{test: "TestOutOfOfficePerformance.test_leave_im_status_performance_user_leave_offline", reason: "assertQueryCount: 3 queries, the test expects 2 (hr_homeworking's im_status, as above)"},
			{test: "TestOutOfOfficePerformance.test_leave_im_status_performance_partner_leave_offline", reason: "assertQueryCount: 5 queries, the test expects 4 (hr_homeworking's im_status, as above)"},
			{test: "TestHrHolidaysTour.test_hr_holidays_tour", reason: "intermittent: step 17 races the list reload after approving; the approved leave leaves the 'Waiting For Me' list, and the empty list's tbody (the step's other branch) is hidden under the empty-state helper, so the step times out (LEARNINGS)"},
		]
		known_not_run: [{tests: ["addons/hr_holidays/tests/test_hr_holidays_tour.py"], reason: "its only test is a known upstream failure (known_failures.cue), tagged out"}]
	}
	hr_work_entry: known_failures: [
		{test: "TestWorkEntryType.test_default_country_is_current_company_country", reason: "[upstream-code, base=35759cd2, expiry=next-upstream-pin] model field has no default in upstream source; reproduced on base 35759cd2 in both demo modes (board 464)"},
	]
	l10n_ch: known_failures: [
		{test: "QRPrintTest.test_action_single_send_and_print_and_info_message", os: "darwin", reason: "renders the invoice PDF with allow_pdf_render(): on darwin the env has no wkhtmltopdf (qtwebkit is Linux-only in nixpkgs)"},
		{test: "QRPrintTest.test_action_batch_send_and_print_and_info_message", os: "darwin", reason: "renders the invoice PDF with allow_pdf_render(): on darwin the env has no wkhtmltopdf (qtwebkit is Linux-only in nixpkgs)"},
	]
	l10n_ch_pos: {
		known_failures: [{test: "TestUi.test_l10n_ch_pos_pay_later_invoice_has_bank_partner", reason: "writes res.partner's contact_address_complete, which no addon at the pin defines (KeyError)"}]
		not_run: [{tests: ["addons/l10n_ch_pos/tests/test_frontend.py"], reason: "its only test is a known upstream failure (known_failures.cue), tagged out"}]
	}
	l10n_dk: known_failures: [
		{test: "TestUBLDKOIOUBL21.test_oioubl_export_import_with_discount", reason: "[upstream-unverified, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (tax_ids [136] != [135]; board 070/071)"},
	]
	l10n_fr_account: {
		known_failures: [{test: "TestFrTaxReport.test_t_taxes_balance_check_no_warning", reason: "calls account.report.get_options, which only enterprise's account_reports defines (AttributeError)"}]
		not_run: [{tests: ["addons/l10n_fr_account/tests/test_fr_tax_report.py"], reason: "its only test is a known upstream failure (known_failures.cue), tagged out"}]
	}
	l10n_hr_edi: known_failures: [
		{test: "TestHrEdiFlowsMocked.test_20_receive_invoice", reason: "[upstream-unverified, base=ad6d1d92, expiry=next-upstream-pin] fails identically on clean full-tree base ad6d1d92 (line name 'Pedal Bin' != False; board 070/071)"},
	]
	l10n_tw_edi_ecpay_pos: {
		known_failures: [{test: "L10nTWITestEdiPosOrderUI", reason: "each of its tours fails as the POS opens: the new order's setup reads is_company of an undefined partner (UncaughtTypeError)"}]
		not_run: [{tests: ["addons/l10n_tw_edi_ecpay_pos/tests/test_edi_pos_order_ui.py"], reason: "its only class is a known upstream failure (known_failures.cue), tagged out"}]
	}
	mail: known_failures: [
		{test: "TestMailPublicPage.test_discuss_channel_public_page_as_admin", reason: "tour discuss_channel_public_tour.js times out waiting for channel welcome view when website is installed in the template DB"},
		{test: "TestMailPublicPage.test_mail_group_public_page_as_admin", reason: "tour discuss_channel_public_tour.js times out when website is installed in the template DB, as above"},
		{test: "TestMailPublicPage.test_discuss_channel_public_page_as_guest", reason: "tour discuss_channel_as_guest_tour.js times out when website is installed in the template DB, as above"},
		{test: "TestMailPublicPage.test_discuss_channel_public_page_call_public", reason: "tour discuss_channel_call_public_tour.js times out when website is installed in the template DB, as above"},
		{test: "TestMailPublicPage.test_mail_group_public_page_as_guest", reason: "tour discuss_channel_as_guest_tour.js times out when website is installed in the template DB, as above"},
		{test: "TestMailPublicPage.test_discuss_channel_public_page_as_internal", reason: "tour discuss_channel_public_tour.js times out when website is installed in the template DB, as above"},
		{test: "TestMailPublicPage.test_mail_group_public_page_as_internal", reason: "tour discuss_channel_public_tour.js times out when website is installed in the template DB, as above"},
		{test: "TestMailPublicPage.test_discuss_channel_public_page_as_portal", reason: "tour discuss_channel_public_tour.js times out when website is installed in the template DB, as above"},
		{test: "TestMailPublicPage.test_mail_group_public_page_as_portal", reason: "tour discuss_channel_public_tour.js times out when website is installed in the template DB, as above"},
		{test: "TestMailPublicPage.test_sidebar_in_public_page", reason: "tour sidebar_in_public_page_tour times out when website is installed in the template DB, as above"},
	]
	mrp: known_failures: [
		{test: "TestMrpOrder.test_mo_without_resource_calendar", reason: "[upstream-code, base=35759cd2, expiry=next-upstream-pin] test role list lacks Administrator ACL for resource.calendar create; reproduced on base 35759cd2 in both demo modes (board 464)"},
	]
	mrp_subcontracting_account: known_failures: [
		{test: "TestAccountSubcontractingFlows.test_subcontract_cost_different_when_standard_price", reason: "[upstream-code, base=5c905970, expiry=next-upstream-pin] unmodified failure reproduced 1/1 on protected base 5c905970 (board 494); frozen-clock control on merge 96ae3518 isolated the 1s backdate valuation race in mrp_subcontracting/models/stock_picking.py:64-70 (board 503)"},
	]
	point_of_sale: known_failures: [
		{test: "MobileTestUi.test_combo_price_unchanged_with_lot_tracked_product", reason: "pre-existing upstream failure on 19.0 (reproduced 3/3 on base dd153b3cb4 and bc0143cc36 at 1c and 2c): step 13/23 mobile viewport lot autocomplete dropdown never mounts; desktop TestUi still runs"},
		{test: "TestUi.test_pos_open_ui_button", reason: "[env-chrome-headless-shell, base=ad6d1d92, expiry=next-upstream-pin] chrome-headless-shell (reproduced identically on both 151.0.7922.34 and 158.0.8127.88) times out after expectUnloadPage with 2 spawned tabs in chrome_tour.js:339"},
		{test: "MobileTestUi.test_pos_open_ui_button", reason: "[env-chrome-headless-shell, base=ad6d1d92, expiry=next-upstream-pin] chrome-headless-shell (reproduced identically on both 151.0.7922.34 and 158.0.8127.88) times out after expectUnloadPage with 2 spawned tabs in chrome_tour.js:339"},
	]
	pos_restaurant: known_failures: [
		{test: "TestFrontend.test_01_pos_restaurant", reason: "tour pos_restaurant_sync, step 40: table 5 never shows on the floor map"},
	]
	pos_self_order: known_failures: [
		{test: "TestSelfOrderMobile.test_self_order_snooze_service", reason: "[upstream-code, base=35759cd2, expiry=next-upstream-pin] upstream dialog redesign removed radio input targeted by tour; reproduced on base 35759cd2 in both demo modes (board 464)"},
	]
	project: {
		known_failures: [
			{test: "TestImportFiles.test_import_task_template_xls", reason: "project/static/xls/tasks_import_template.xlsx: its title row has 11 entries and its first row 12, so the import refuses it"},
			{test: "TestProjectMailFeatures.test_task_creation_removes_email_signatures", reason: "the mail gateway's loop guard drops the second mail (\"created too many project.task\" from its sender), so message_process returns no task"},
		]
		not_run: [{tests: ["addons/project/tests/test_import_files.py"], reason: "its only test is a known upstream failure (known_failures.cue), tagged out"}]
	}
	purchase: {
		known_failures: [{test: "TestImportFiles.test_import_requests_for_quotation_template_xls", reason: "the import template's vendor is 'Deco Addict', a demo partner the pin renamed (base res_partner_2 is 'Acme Corporation'): no matching record"}]
		not_run: [{tests: ["addons/purchase/tests/test_import_files.py"], reason: "its only test is a known upstream failure (known_failures.cue), tagged out"}]
	}
	sale: {
		known_failures: [{test: "TestImportFiles.test_import_quotation_template_xls", reason: "the import template's customer on S00003 is 'Deco Addict', a demo partner the pin renamed (base res_partner_2 is 'Acme Corporation'): no matching record"}]
		not_run: [{tests: ["addons/sale/tests/test_import_files.py"], reason: "its only test is a known upstream failure (known_failures.cue), tagged out"}]
	}
	sale_purchase: known_failures: [
		{test: "TestSalePurchase.test_sale_purchase_forecasted_stock_without_stock", reason: "[upstream-code, base=35759cd2, expiry=next-upstream-pin] 25.0 != 15.0; reproduced across all 3 install-set controls on base 35759cd2 (board 468)"},
	]
	sale_stock: known_failures: [
		{test: "TestAngloSaxonValuation.test_fifo_uom_computation", reason: "[upstream-code, base=35759cd2, expiry=next-upstream-pin] 24.0 != 12.0; reproduced across all 4 install-set and demo controls on base 35759cd2 (board 468)"},
	]
	sale_timesheet: {
		known_failures: [
			{test: "TestPortalSaleTimesheet.test_sale_timesheet_linked_to_draft_sol_portal", reason: "[upstream-code, base=35759cd2, expiry=next-upstream-pin] Community test sets Enterprise-only field account.analytic.line.validated; reproduced on base 35759cd2 (board 467)"},
		]
		known_not_run: [{tests: ["addons/sale_timesheet/tests/test_sale_timesheet_portal.py"], reason: "its only test is a known upstream failure (known_failures.cue, base=35759cd2, expiry=next-upstream-pin), tagged out"}]
	}
	auth_timeout: known_failures: [
		{test: "TestAuthTimeoutHttp.test_auth_timeout_tour", reason: "[provisional-upstream-race, base=ad6d1d92, expiry=next-upstream-pin] inactivity tour failed 2/2 on mac1 under Chrome 151 with two distinct signatures: A1 timed out at step 2 waiting 10s for the identity form, while A2 passed identity/password confirmation and failed at step 7 because RPC remained blocked; attribution provisional pending complete-source and recording controls (board 084-sol/115-sol)"},
	]
	test_base: known_failures: [
		{test: "TestLxml.test_aria_preserved", reason: "[upstream-toolchain, base=ad6d1d92, expiry=next-upstream-pin] newer lxml_html_clean in enve.lock strips role/aria-live despite Odoo monkeypatch (board 075-sol)"},
		{test: "TestSafeEvalRuntime.test_trust_wrapped_modules", reason: "[upstream-toolchain, base=ad6d1d92, expiry=next-upstream-pin] SafeEval rejects zoneinfo.ZoneInfo under locked Python version (board 075-sol)"},
	]
	test_http: known_failures: [
		{test: "TestSessionStore", reason: "[upstream-code, base=ad6d1d92, expiry=next-upstream-pin] test02/test03/test04 remove temporary session dir while module-level functools.cache session_store() keeps referencing it, poisoning subsequent tests in the same process (board 075-sol/092-sol)"},
	]
	test_website_modules: known_failures: [
		{test: "TestWebsiteAllPerformance.test_perf_sql_queries_shop", reason: "_check_url_hot_query('/shop'): 55 queries run, the test expects 56 (product_ribbon query count differs by 1 with demo data)"},
		{test: "TestWebsiteAllPerformanceShop.test_perf_sql_queries_shop", reason: "_check_url_hot_query('/shop'): 55 queries run, the test expects 56 (product_ribbon query count differs by 1 with demo data)"},
	]
	html_editor: known_failures: [
		{test: "WebSuite", cross_module: true, reason: "cross-module desktop HOOT suite moved to dedicated budgeted web_hoot:hoot_desktop job so html_editor:test shards stay within budget without duplicating @html_editor HOOT cases (board 117-sol/122-sol)"},
		{test: "MobileWebSuite", cross_module: true, reason: "cross-module mobile HOOT suite moved to dedicated budgeted web_hoot:hoot_mobile job so html_editor:test shards stay within budget without duplicating @html_editor HOOT cases (board 117-sol/122-sol)"},
	]
	web: known_failures: [
		{test: "TestMenusDemoLight.test_01_click_apps_menus_as_demo", reason: "the clickbot times out (30 s) waiting for the apps menu as demo"},
		{test: "TestCloc.test_cloc_user_space", reason: "[upstream-race, base=ad6d1d92, expiry=next-upstream-pin] tour clicks debug menu 36-47ms before Apps get_views completes (reproduced 2/2 in A1 & A2, debug_items.js:82, board 069-sol/098-sol)"},
		{test: "WebSuite", cross_module: true, reason: "cross-module desktop HOOT suite moved to dedicated budgeted web_hoot:hoot_desktop job so web:test shards stay within budget; module-free -:WebSuite required by Odoo TagsSelector (board 110-sol/117-sol)"},
		{test: "HootSuite.test_hoot", reason: "runs the HOOT framework self-test suite (1800 s timeout) in browser_js (renamed from WebSuite.test_hoot in Odoo 20.1)"},
		{test: "MobileWebSuite", cross_module: true, reason: "cross-module mobile HOOT suite moved to dedicated budgeted web_hoot:hoot_mobile job so web:test shards stay within budget; module-free -:MobileWebSuite required by Odoo TagsSelector (board 110-sol/117-sol)"},
	]
	website: known_failures: [
		{test: "Crawler.test_10_crawl_public", reason: "crawls every URL across all installed website modules in the shared template DB, hitting demo routes outside website"},
		{test: "Crawler.test_20_crawl_demo", reason: "crawls every URL across all installed website modules as demo in the shared template DB"},
		{test: "TestWebsiteFormEditor", reason: "website_form_editor_tour (240 s timeout) times out in headless Chrome waiting for form builder field options"},
		{test: "TestSnippets.test_03_snippets_all_drag_and_drop", reason: "snippets_all_drag_and_drop (600 s timeout) drags every snippet in website.snippets and times out in headless Chrome"},
		{test: "TestSnippets.test_04_countdown_preview", reason: "snippet_countdown tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_05_social_media", reason: "snippet_social_media tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_06_snippet_popup_add_remove", reason: "snippet_popup_add_remove tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_07_image_gallery", reason: "snippet_image_gallery tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_08_table_of_content", reason: "snippet_table_of_content tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_09_snippet_image_gallery", reason: "snippet_image_gallery_remove tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_10_parallax", reason: "test_parallax tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_11_snippet_popup_display_on_click", reason: "snippet_popup_display_on_click tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_12_snippet_images_wall", reason: "snippet_images_wall tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_snippet_popup_with_scrollbar_and_animations", reason: "snippet_popup_and_scrollbar tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_drag_and_drop_on_non_editable", reason: "test_drag_and_drop_on_non_editable tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_snippet_image_gallery_reorder", reason: "snippet_image_gallery_reorder tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_snippet_image_gallery_thumbnail_update", reason: "snippet_image_gallery_thumbnail_update tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_dropdowns_and_header_hide_on_scroll", reason: "dropdowns_and_header_hide_on_scroll tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_snippet_image", reason: "snippet_image tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_rating_snippet", reason: "snippet_rating tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_custom_popup_snippet", reason: "custom_popup_snippet tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_snippet_popup_open_on_top", reason: "snippet_popup_open_on_top tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_tabs_snippet", reason: "snippet_tabs tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_snippet_popup_esc", reason: "snippet_popup_esc tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_cookie_bar_updates_gtag_consent", reason: "cookie_bar_updates_gtag_consent tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestSnippets.test_shape_color_sync_with_theme_color", reason: "shape_color_sync_with_theme_color tour times out waiting for iframe editor preview in headless Chrome"},
		{test: "TestUi.test_17_website_edit_menus", reason: "[upstream-race, ci-intermittent, guard-repro=541, base=bb83296d, expiry=next-upstream-pin] ToolbarPlugin._updateToolbar checks !this.document.isConnected (still true on detached iframe) while defaultView is null, crashing getComputedStyle after menu-save iframe reload (recurring CI intermittent, deterministic Chrome 151 guard repro on identical base blob e736e657, board 440/539/541/546)"},
		{test: "TestUiTranslate.test_admin_tour_rte_translator", reason: "[upstream-race, ci-intermittent, expiry=next-upstream-pin] pre-existing upstream Odoo Owl hydration race at step 13/93 (+38ms click before +273ms Owl startup, identical across #32 & #34, board 561/563/620-sol)"}
	]
	website_sale: {
		known_failures: [
			{test: "TestCustomize.test_01_admin_shop_custom_attribute_value_tour", reason: "a_shop_custom_attribute_value tour times out in headless Chrome"},
			{test: "TestCustomize.test_02_admin_shop_custom_attribute_value_tour", reason: "shop_custom_attribute_value tour times out in headless Chrome"},
			{test: "TestCustomize.test_03_public_tour_shop_dynamic_variants", reason: "tour_shop_dynamic_variants tour times out in headless Chrome"},
			{test: "TestCustomize.test_04_portal_tour_deleted_archived_variants", reason: "tour_shop_deleted_archived_variants tour times out in headless Chrome"},
			{test: "TestCustomize.test_05_demo_tour_no_variant_attribute", reason: "tour_shop_no_variant_attribute tour times out in headless Chrome"},
			{test: "TestCustomize.test_07_editor_shop", reason: "shop_editor tour times out in headless Chrome"},
			{test: "TestCustomize.test_08_portal_tour_archived_variant_multiple_attributes", reason: "tour_shop_archived_variant_multi tour times out in headless Chrome"},
			{test: "TestCustomize.test_09_pills_variant", reason: "test_09_pills_variant tour times out in headless Chrome"},
			{test: "TestCustomize.test_10_multi_checkbox_attribute", reason: "tour_shop_multi_checkbox tour times out in headless Chrome"},
			{test: "TestCustomize.test_11_shop_editor_set_product_ribbon", reason: "shop_editor_set_product_ribbon tour times out in headless Chrome"},
			{test: "TestCustomize.test_12_multi_checkbox_attribute_single_value", reason: "tour_shop_multi_checkbox_single_value tour times out in headless Chrome"},
			{test: "TestCustomize.test_shop_editor_no_alternative_products_visibility", reason: "shop_editor_no_alternative_products_visibility_tour times out in headless Chrome"},
			{test: "TestCustomize.test_13_shop_editor_create_and_set_product_ribbon", reason: "shop_editor_create_and_set_product_ribbon tour times out in headless Chrome"},
			{test: "TestWebsiteSalePerformanceWithTrackedProducts.test_shop_page_generation", reason: "[upstream-code, base=644967a2, expiry=next-upstream-pin] expected 27 queries, observed 25 (res_users -1, res_partner -1); reproduced 4/4 isolated on base 644967a2 across demo/test-data/skip-auto-install controls (board 422)"},
		]
		not_run: [{tests: ["addons/website_sale/tests/test_customize.py"], reason: "its only class is a known upstream failure (known_failures.cue), tagged out"}]
	}
}
