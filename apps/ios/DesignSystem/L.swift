// GENERATED FILE — DO NOT EDIT.
// Source: shared/strings/*.json
// Regenerate: node tools/gen-strings.mjs

import Foundation

public enum L {
    public static var appName: String { String(localized: "app_name") }
    public static var tabReport: String { String(localized: "tab_report") }
    public static var tabRooms: String { String(localized: "tab_rooms") }
    public static var tabCompare: String { String(localized: "tab_compare") }
    public static var tabApproval: String { String(localized: "tab_approval") }
    public static var tabSettings: String { String(localized: "tab_settings") }
    public static var onboardingHeadline: String { String(localized: "onboarding_headline") }
    public static var onboardingBody: String { String(localized: "onboarding_body") }
    public static var onboardingStart: String { String(localized: "onboarding_start") }
    public static var onboardingDemo: String { String(localized: "onboarding_demo") }
    public static var legalBoundary: String { String(localized: "legal_boundary") }
    public static var reportKindMoveIn: String { String(localized: "report_kind_move_in") }
    public static var reportKindMoveOut: String { String(localized: "report_kind_move_out") }
    public static var chipMoveIn: String { String(localized: "chip_move_in") }
    public static var chipMoveOut: String { String(localized: "chip_move_out") }
    public static var statusDraft: String { String(localized: "status_draft") }
    public static var statusSent: String { String(localized: "status_sent") }
    public static var statusApproved: String { String(localized: "status_approved") }
    public static var statusDisputed: String { String(localized: "status_disputed") }
    public static var statusLocked: String { String(localized: "status_locked") }
    public static var roleTenant: String { String(localized: "role_tenant") }
    public static var roleLandlord: String { String(localized: "role_landlord") }
    public static var roleAgent: String { String(localized: "role_agent") }
    public static var badgeDone: String { String(localized: "badge_done") }
    public static var badgeMissing: String { String(localized: "badge_missing") }
    public static var modelTurn: String { String(localized: "model_turn") }
    public static var modelLabel: String { String(localized: "model_label") }
    public static func reportProgress(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible, _ a2: CustomStringConvertible) -> String {
        String(format: String(localized: "report_progress"), a0.description, a1.description, a2.description)
    }
    public static func reportMenuItem(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible, _ a2: CustomStringConvertible) -> String {
        String(format: String(localized: "report_menu_item"), a0.description, a1.description, a2.description)
    }
    public static func reportMenuLabel(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "report_menu_label"), a0.description)
    }
    public static var roomNotCaptured: String { String(localized: "room_not_captured") }
    public static func roomSummary(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "room_summary"), a0.description)
    }
    public static func roomSummaryNotes(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible) -> String {
        String(format: String(localized: "room_summary_notes"), a0.description, a1.description)
    }
    public static var roomDetailHint: String { String(localized: "room_detail_hint") }
    public static var roomLiving: String { String(localized: "room_living") }
    public static var roomLivingStudio: String { String(localized: "room_living_studio") }
    public static var roomKitchen: String { String(localized: "room_kitchen") }
    public static var roomBath: String { String(localized: "room_bath") }
    public static var roomBathUpper: String { String(localized: "room_bath_upper") }
    public static var roomBalcony: String { String(localized: "room_balcony") }
    public static var roomTerrace: String { String(localized: "room_terrace") }
    public static var roomHall: String { String(localized: "room_hall") }
    public static var roomWc: String { String(localized: "room_wc") }
    public static var roomMeters: String { String(localized: "room_meters") }
    public static func roomBed(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "room_bed"), a0.description)
    }
    public static var actionNewReport: String { String(localized: "action_new_report") }
    public static var actionDeleteReport: String { String(localized: "action_delete_report") }
    public static var actionOpenRoom: String { String(localized: "action_open_room") }
    public static var actionAddPhoto: String { String(localized: "action_add_photo") }
    public static var actionCaptureRoom: String { String(localized: "action_capture_room") }
    public static var actionEnterMeters: String { String(localized: "action_enter_meters") }
    public static var actionCaptureMeters: String { String(localized: "action_capture_meters") }
    public static var actionReadMeter: String { String(localized: "action_read_meter") }
    public static var actionCancel: String { String(localized: "action_cancel") }
    public static var actionClose: String { String(localized: "action_close") }
    public static var actionDelete: String { String(localized: "action_delete") }
    public static var actionSave: String { String(localized: "action_save") }
    public static var actionAdd: String { String(localized: "action_add") }
    public static var actionCreate: String { String(localized: "action_create") }
    public static var actionOk: String { String(localized: "action_ok") }
    public static var actionShare: String { String(localized: "action_share") }
    public static var actionOpenSettings: String { String(localized: "action_open_settings") }
    public static var actionMarkDamage: String { String(localized: "action_mark_damage") }
    public static var actionSaveDamage: String { String(localized: "action_save_damage") }
    public static var actionDeleteDamage: String { String(localized: "action_delete_damage") }
    public static var actionStartMoveOut: String { String(localized: "action_start_move_out") }
    public static var actionFaceToFace: String { String(localized: "action_face_to_face") }
    public static var actionSendLink: String { String(localized: "action_send_link") }
    public static func actionNewVersion(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "action_new_version"), a0.description)
    }
    public static var actionPdf: String { String(localized: "action_pdf") }
    public static var actionApproveLock: String { String(localized: "action_approve_lock") }
    public static var actionObject: String { String(localized: "action_object") }
    public static var actionShareDemo: String { String(localized: "action_share_demo") }
    public static var actionCreateLink: String { String(localized: "action_create_link") }
    public static var actionShareLink: String { String(localized: "action_share_link") }
    public static var actionRefreshStatus: String { String(localized: "action_refresh_status") }
    public static var actionSignIn: String { String(localized: "action_sign_in") }
    public static var actionSignOut: String { String(localized: "action_sign_out") }
    public static var actionSendCode: String { String(localized: "action_send_code") }
    public static var actionResendCode: String { String(localized: "action_resend_code") }
    public static var actionVerifyCode: String { String(localized: "action_verify_code") }
    public static var actionChangeEmail: String { String(localized: "action_change_email") }
    public static func actionBuy(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "action_buy"), a0.description)
    }
    public static var actionRestore: String { String(localized: "action_restore") }
    public static var actionRetryProducts: String { String(localized: "action_retry_products") }
    public static var actionSeePack: String { String(localized: "action_see_pack") }
    public static var actionShareArchive: String { String(localized: "action_share_archive") }
    public static var actionDeleteAccount: String { String(localized: "action_delete_account") }
    public static var actionDeleteLocal: String { String(localized: "action_delete_local") }
    public static var actionUseLocation: String { String(localized: "action_use_location") }
    public static var actionUseSample: String { String(localized: "action_use_sample") }
    public static var emptyReportTitle: String { String(localized: "empty_report_title") }
    public static var emptyReportMessage: String { String(localized: "empty_report_message") }
    public static var emptyRoomsMessage: String { String(localized: "empty_rooms_message") }
    public static var emptyCompareMessage: String { String(localized: "empty_compare_message") }
    public static var emptyApprovalMessage: String { String(localized: "empty_approval_message") }
    public static var deleteReportTitle: String { String(localized: "delete_report_title") }
    public static var deleteReportMessage: String { String(localized: "delete_report_message") }
    public static var deletePhotoTitle: String { String(localized: "delete_photo_title") }
    public static var deletePhotoMessage: String { String(localized: "delete_photo_message") }
    public static var alertStorageTitle: String { String(localized: "alert_storage_title") }
    public static var errorTitle: String { String(localized: "error_title") }
    public static var addRoomTitle: String { String(localized: "add_room_title") }
    public static var addRoomSubtitle: String { String(localized: "add_room_subtitle") }
    public static var addRoomPlaceholder: String { String(localized: "add_room_placeholder") }
    public static var detailsTitle: String { String(localized: "details_title") }
    public static func detailsSubtitle(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "details_subtitle"), a0.description)
    }
    public static var damagesAndMetersTitle: String { String(localized: "damages_and_meters_title") }
    public static func damagesAndMetersSubtitle(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible) -> String {
        String(format: String(localized: "damages_and_meters_subtitle"), a0.description, a1.description)
    }
    public static func compareTitle(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "compare_title"), a0.description)
    }
    public static func compareMoment(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible) -> String {
        String(format: String(localized: "compare_moment"), a0.description, a1.description)
    }
    public static var compareNoDate: String { String(localized: "compare_no_date") }
    public static var compareSlider: String { String(localized: "compare_slider") }
    public static var compareNoMoveOut: String { String(localized: "compare_no_move_out") }
    public static var compareNoDamage: String { String(localized: "compare_no_damage") }
    public static var compareKnown: String { String(localized: "compare_known") }
    public static var compareNew: String { String(localized: "compare_new") }
    public static var comparePhotos: String { String(localized: "compare_photos") }
    public static var compareNoMoveInPhoto: String { String(localized: "compare_no_move_in_photo") }
    public static var compareNoMoveOutPhoto: String { String(localized: "compare_no_move_out_photo") }
    public static func photoFingerprint(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "photo_fingerprint"), a0.description)
    }
    public static var photoMissing: String { String(localized: "photo_missing") }
    public static func photoOf(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "photo_of"), a0.description)
    }
    public static var photoMarkHint: String { String(localized: "photo_mark_hint") }
    public static func photoDelete(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "photo_delete"), a0.description)
    }
    public static var approvalTitleOpen: String { String(localized: "approval_title_open") }
    public static var approvalSubtitleOpen: String { String(localized: "approval_subtitle_open") }
    public static var approvalTitleLocked: String { String(localized: "approval_title_locked") }
    public static var approvalSubtitleLocked: String { String(localized: "approval_subtitle_locked") }
    public static var partyOther: String { String(localized: "party_other") }
    public static func partyRow(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible) -> String {
        String(format: String(localized: "party_row"), a0.description, a1.description)
    }
    public static var pdfTitle: String { String(localized: "pdf_title") }
    public static var pdfSubtitle: String { String(localized: "pdf_subtitle") }
    public static var pdfPreview: String { String(localized: "pdf_preview") }
    public static var pdfWorking: String { String(localized: "pdf_working") }
    public static var handoverTitle: String { String(localized: "handover_title") }
    public static var handoverFooter: String { String(localized: "handover_footer") }
    public static var fingerprintTitle: String { String(localized: "fingerprint_title") }
    public static var integrityFooterNote: String { String(localized: "integrity_footer_note") }
    public static var historyTitle: String { String(localized: "history_title") }
    public static func historyRow(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible) -> String {
        String(format: String(localized: "history_row"), a0.description, a1.description)
    }
    public static var historyLocal: String { String(localized: "history_local") }
    public static func historyRemote(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible) -> String {
        String(format: String(localized: "history_remote"), a0.description, a1.description)
    }
    public static var faceToFaceTitle: String { String(localized: "face_to_face_title") }
    public static var faceToFaceConfirm: String { String(localized: "face_to_face_confirm") }
    public static var statusPrepared: String { String(localized: "status_prepared") }
    public static var objectionWho: String { String(localized: "objection_who") }
    public static var faceToFaceFooter: String { String(localized: "face_to_face_footer") }
    public static var fieldPartyName: String { String(localized: "field_party_name") }
    public static var objectionTitle: String { String(localized: "objection_title") }
    public static var objectionPlaceholder: String { String(localized: "objection_placeholder") }
    public static var objectionFooter: String { String(localized: "objection_footer") }
    public static var shareLinkTitle: String { String(localized: "share_link_title") }
    public static var shareLinkFooter: String { String(localized: "share_link_footer") }
    public static var shareDemoFooter: String { String(localized: "share_demo_footer") }
    public static var shareRecipientTitle: String { String(localized: "share_recipient_title") }
    public static var fieldRecipientParty: String { String(localized: "field_recipient_party") }
    public static var fieldRecipientEmail: String { String(localized: "field_recipient_email") }
    public static var shareSignInTitle: String { String(localized: "share_sign_in_title") }
    public static var shareSignInFooter: String { String(localized: "share_sign_in_footer") }
    public static var shareStatusTitle: String { String(localized: "share_status_title") }
    public static var shareWorking: String { String(localized: "share_working") }
    public static var shareLinkReady: String { String(localized: "share_link_ready") }
    public static func shareStatusNow(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "share_status_now"), a0.description)
    }
    public static var shareStatusOutdated: String { String(localized: "share_status_outdated") }
    public static func shareMessage(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible, _ a2: CustomStringConvertible, _ a3: CustomStringConvertible) -> String {
        String(format: String(localized: "share_message"), a0.description, a1.description, a2.description, a3.description)
    }
    public static var paywallTitle: String { String(localized: "paywall_title") }
    public static var paywallSubtitle: String { String(localized: "paywall_subtitle") }
    public static var paywallRooms: String { String(localized: "paywall_rooms") }
    public static var paywallPdf: String { String(localized: "paywall_pdf") }
    public static var paywallApproval: String { String(localized: "paywall_approval") }
    public static var paywallCompare: String { String(localized: "paywall_compare") }
    public static var paywallActive: String { String(localized: "paywall_active") }
    public static var purchaseUnavailable: String { String(localized: "purchase_unavailable") }
    public static var purchaseDone: String { String(localized: "purchase_done") }
    public static var purchaseFailed: String { String(localized: "purchase_failed") }
    public static var purchasePending: String { String(localized: "purchase_pending") }
    public static var purchaseRestored: String { String(localized: "purchase_restored") }
    public static var purchaseNoneFound: String { String(localized: "purchase_none_found") }
    public static var purchaseRestoreFailed: String { String(localized: "purchase_restore_failed") }
    public static var linkPrivacy: String { String(localized: "link_privacy") }
    public static var linkTerms: String { String(localized: "link_terms") }
    public static var linkSupport: String { String(localized: "link_support") }
    public static var settingsAccount: String { String(localized: "settings_account") }
    public static var settingsAccountFooter: String { String(localized: "settings_account_footer") }
    public static var accountSignedIn: String { String(localized: "account_signed_in") }
    public static var accountAppleRelay: String { String(localized: "account_apple_relay") }
    public static var accountPending: String { String(localized: "account_pending") }
    public static var accountWifiOnly: String { String(localized: "account_wifi_only") }
    public static var fieldEmail: String { String(localized: "field_email") }
    public static var fieldCode: String { String(localized: "field_code") }
    public static var signOutTitle: String { String(localized: "sign_out_title") }
    public static var signOutMessage: String { String(localized: "sign_out_message") }
    public static var deleteAccountTitle: String { String(localized: "delete_account_title") }
    public static var deleteAccountMessage: String { String(localized: "delete_account_message") }
    public static var deleteLocalTitle: String { String(localized: "delete_local_title") }
    public static var deleteLocalMessage: String { String(localized: "delete_local_message") }
    public static var settingsPurchase: String { String(localized: "settings_purchase") }
    public static var settingsData: String { String(localized: "settings_data") }
    public static var settingsDataFooter: String { String(localized: "settings_data_footer") }
    public static var settingsRetention: String { String(localized: "settings_retention") }
    public static var settingsExport: String { String(localized: "settings_export") }
    public static var exportWorking: String { String(localized: "export_working") }
    public static func retentionYears(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "retention_years"), a0.description)
    }
    public static var retentionNever: String { String(localized: "retention_never") }
    public static var retentionAskTitle: String { String(localized: "retention_ask_title") }
    public static func retentionAskMessage(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible) -> String {
        String(format: String(localized: "retention_ask_message"), a0.description, a1.description)
    }
    public static var retentionKeep: String { String(localized: "retention_keep") }
    public static var settingsAbout: String { String(localized: "settings_about") }
    public static var settingsVersion: String { String(localized: "settings_version") }
    public static var newReportTitle: String { String(localized: "new_report_title") }
    public static var sectionHome: String { String(localized: "section_home") }
    public static var fieldHomeName: String { String(localized: "field_home_name") }
    public static var fieldHomeType: String { String(localized: "field_home_type") }
    public static var fieldFurnished: String { String(localized: "field_furnished") }
    public static var fieldCity: String { String(localized: "field_city") }
    public static var fieldAddress: String { String(localized: "field_address") }
    public static var fieldUnit: String { String(localized: "field_unit") }
    public static var homeDuplex: String { String(localized: "home_duplex") }
    public static var sectionParties: String { String(localized: "section_parties") }
    public static var sectionPartiesFooter: String { String(localized: "section_parties_footer") }
    public static func fieldRoleName(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "field_role_name"), a0.description)
    }
    public static func fieldRoleEmail(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "field_role_email"), a0.description)
    }
    public static var sectionPaint: String { String(localized: "section_paint") }
    public static var sectionPaintFooter: String { String(localized: "section_paint_footer") }
    public static var fieldPaint: String { String(localized: "field_paint") }
    public static var fieldPaintNote: String { String(localized: "field_paint_note") }
    public static var paintFresh: String { String(localized: "paint_fresh") }
    public static var paintClean: String { String(localized: "paint_clean") }
    public static var paintNone: String { String(localized: "paint_none") }
    public static var paintTenant: String { String(localized: "paint_tenant") }
    public static var sectionKeys: String { String(localized: "section_keys") }
    public static func fieldDoorKeys(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "field_door_keys"), a0.description)
    }
    public static func fieldBuildingTags(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "field_building_tags"), a0.description)
    }
    public static func fieldRemotes(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "field_remotes"), a0.description)
    }
    public static func fieldMailboxKeys(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "field_mailbox_keys"), a0.description)
    }
    public static func fieldSiteCards(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "field_site_cards"), a0.description)
    }
    public static var fieldLockChanged: String { String(localized: "field_lock_changed") }
    public static var sectionDeposit: String { String(localized: "section_deposit") }
    public static var sectionDepositFooter: String { String(localized: "section_deposit_footer") }
    public static var fieldDeposit: String { String(localized: "field_deposit") }
    public static var fieldCurrency: String { String(localized: "field_currency") }
    public static var currencyGold: String { String(localized: "currency_gold") }
    public static var fieldPayment: String { String(localized: "field_payment") }
    public static var payTransfer: String { String(localized: "pay_transfer") }
    public static var payDeposit: String { String(localized: "pay_deposit") }
    public static var payCash: String { String(localized: "pay_cash") }
    public static var fieldRefundNote: String { String(localized: "field_refund_note") }
    public static var fieldDuesCleared: String { String(localized: "field_dues_cleared") }
    public static var fieldDuesNote: String { String(localized: "field_dues_note") }
    public static var sectionSystems: String { String(localized: "section_systems") }
    public static var fieldBoiler: String { String(localized: "field_boiler") }
    public static var fieldDamp: String { String(localized: "field_damp") }
    public static var fieldWindows: String { String(localized: "field_windows") }
    public static var fieldPlumbing: String { String(localized: "field_plumbing") }
    public static var systemWorks: String { String(localized: "system_works") }
    public static var systemFaulty: String { String(localized: "system_faulty") }
    public static var systemAbsent: String { String(localized: "system_absent") }
    public static var fixturesTitle: String { String(localized: "fixtures_title") }
    public static var fieldFixture: String { String(localized: "field_fixture") }
    public static var fieldReturnedAt: String { String(localized: "field_returned_at") }
    public static var fieldReceivedBy: String { String(localized: "field_received_by") }
    public static var fieldStatement: String { String(localized: "field_statement") }
    public static func lockedNotice(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "locked_notice"), a0.description)
    }
    public static var metersTitle: String { String(localized: "meters_title") }
    public static var metersSubtitle: String { String(localized: "meters_subtitle") }
    public static var metersFooter: String { String(localized: "meters_footer") }
    public static var meterElectric: String { String(localized: "meter_electric") }
    public static var meterWater: String { String(localized: "meter_water") }
    public static var meterGas: String { String(localized: "meter_gas") }
    public static func meterValue(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible) -> String {
        String(format: String(localized: "meter_value"), a0.description, a1.description)
    }
    public static var meterReading: String { String(localized: "meter_reading") }
    public static var meterCheck: String { String(localized: "meter_check") }
    public static var meterNotRead: String { String(localized: "meter_not_read") }
    public static var fieldSubscriber: String { String(localized: "field_subscriber") }
    public static var damagesTitle: String { String(localized: "damages_title") }
    public static var damagesEmpty: String { String(localized: "damages_empty") }
    public static func damageRow(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible) -> String {
        String(format: String(localized: "damage_row"), a0.description, a1.description)
    }
    public static var damageTitle: String { String(localized: "damage_title") }
    public static var damageEditTitle: String { String(localized: "damage_edit_title") }
    public static var damageHint: String { String(localized: "damage_hint") }
    public static var damageArea: String { String(localized: "damage_area") }
    public static var damageSize: String { String(localized: "damage_size") }
    public static func damagePosition(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible) -> String {
        String(format: String(localized: "damage_position"), a0.description, a1.description)
    }
    public static var damageMoveLeft: String { String(localized: "damage_move_left") }
    public static var damageMoveRight: String { String(localized: "damage_move_right") }
    public static var damageMoveUp: String { String(localized: "damage_move_up") }
    public static var damageMoveDown: String { String(localized: "damage_move_down") }
    public static var damageNoteTitle: String { String(localized: "damage_note_title") }
    public static var damageNotePlaceholder: String { String(localized: "damage_note_placeholder") }
    public static var damageKind: String { String(localized: "damage_kind") }
    public static var damageKnown: String { String(localized: "damage_known") }
    public static var severityScratch: String { String(localized: "severity_scratch") }
    public static var severityBroken: String { String(localized: "severity_broken") }
    public static var severityStain: String { String(localized: "severity_stain") }
    public static var severityMissing: String { String(localized: "severity_missing") }
    public static var severityNotWorking: String { String(localized: "severity_not_working") }
    public static func captureStep(_ a0: CustomStringConvertible, _ a1: CustomStringConvertible, _ a2: CustomStringConvertible) -> String {
        String(format: String(localized: "capture_step"), a0.description, a1.description, a2.description)
    }
    public static var captureShutter: String { String(localized: "capture_shutter") }
    public static var captureLibrary: String { String(localized: "capture_library") }
    public static var captureVideo: String { String(localized: "capture_video") }
    public static var ghostShow: String { String(localized: "ghost_show") }
    public static var ghostHide: String { String(localized: "ghost_hide") }
    public static var stepWide: String { String(localized: "step_wide") }
    public static var stepWideHint: String { String(localized: "step_wide_hint") }
    public static var stepWalls: String { String(localized: "step_walls") }
    public static var stepWallsHint: String { String(localized: "step_walls_hint") }
    public static var stepFloor: String { String(localized: "step_floor") }
    public static var stepFloorHint: String { String(localized: "step_floor_hint") }
    public static var stepCeiling: String { String(localized: "step_ceiling") }
    public static var stepCeilingHint: String { String(localized: "step_ceiling_hint") }
    public static var stepDoors: String { String(localized: "step_doors") }
    public static var stepDoorsHint: String { String(localized: "step_doors_hint") }
    public static var stepAppliances: String { String(localized: "step_appliances") }
    public static var stepAppliancesHint: String { String(localized: "step_appliances_hint") }
    public static var cameraDeniedTitle: String { String(localized: "camera_denied_title") }
    public static var cameraDeniedMessage: String { String(localized: "camera_denied_message") }
    public static var locationUnavailable: String { String(localized: "location_unavailable") }
    public static func errorStoreRecovered(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "error_store_recovered"), a0.description)
    }
    public static var errorStoreNotSaved: String { String(localized: "error_store_not_saved") }
    public static var errorNotSignedIn: String { String(localized: "error_not_signed_in") }
    public static var errorMissingFile: String { String(localized: "error_missing_file") }
    public static var errorDemoShare: String { String(localized: "error_demo_share") }
    public static func errorIncompleteUploads(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "error_incomplete_uploads"), a0.description)
    }
    public static var errorSessionExpired: String { String(localized: "error_session_expired") }
    public static func errorServer(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "error_server"), a0.description)
    }
    public static func serverMessage(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "server_message"), a0.description)
    }
    public static var errorEmailInvalid: String { String(localized: "error_email_invalid") }
    public static var errorCodeRequired: String { String(localized: "error_code_required") }
    public static func errorAccountDelete(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "error_account_delete"), a0.description)
    }
    public static var errorApple: String { String(localized: "error_apple") }
    public static var errorExport: String { String(localized: "error_export") }
    public static var errorNoCamera: String { String(localized: "error_no_camera") }
    public static var errorPhotoLoad: String { String(localized: "error_photo_load") }
    public static var errorPhotoSave: String { String(localized: "error_photo_save") }
    public static var errorPhotoTake: String { String(localized: "error_photo_take") }
    public static var authCodeSent: String { String(localized: "auth_code_sent") }
    public static func authSignedIn(_ a0: CustomStringConvertible) -> String {
        String(format: String(localized: "auth_signed_in"), a0.description)
    }
    public static var authSignedInApple: String { String(localized: "auth_signed_in_apple") }
    public static var authSignedOut: String { String(localized: "auth_signed_out") }
    public static var authAccountDeleted: String { String(localized: "auth_account_deleted") }
    public static var demoNoteFloor: String { String(localized: "demo_note_floor") }
    public static var demoNoteWall: String { String(localized: "demo_note_wall") }
    public static var demoNoteWorktop: String { String(localized: "demo_note_worktop") }
    public static var demoNoteCrack: String { String(localized: "demo_note_crack") }
}
