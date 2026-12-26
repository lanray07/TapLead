import XCTest

final class StoreCaptureTests: XCTestCase {
    private func capture(_ app: XCUIApplication, _ language: String, _ screen: String) {
        let image = XCTAttachment(screenshot: app.screenshot())
        image.name = "TapLead-locale-\(language)-\(screen)"
        image.lifetime = .keepAlways
        add(image)
    }

    private func runLocale(_ language: String, _ region: String, _ today: String, _ contacts: String, _ card: String, _ edit: String, _ cancel: String) {
        let app = XCUIApplication()
        app.launchArguments = ["--demo", "-AppleLanguages", "(\(language))", "-AppleLocale", region]
        app.launch()
        defer { app.terminate() }
        XCTAssertTrue(app.tabBars.buttons[today].waitForExistence(timeout: 20), language)
        capture(app, language, "today")
        app.tabBars.buttons[contacts].tap()
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 10))
        capture(app, language, "contacts")
        app.tabBars.buttons[card].tap()
        let button = app.buttons[edit]
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        capture(app, language, "card")
        for _ in 0..<3 { if button.isHittable { break }; app.swipeUp() }
        button.tap()
        XCTAssertTrue(app.buttons[cancel].waitForExistence(timeout: 10))
        capture(app, language, "editor")
    }
    func test00() { runLocale("en", "en_GB", "Today", "Connections", "My card", "Edit card", "Cancel") }
    func test01() { runLocale("ar", "ar_SA", "اليوم", "اتصالات", "بطاقتي", "تحرير البطاقة", "إلغاء") }
    func test02() { runLocale("bn", "bn_BD", "আজ", "সংযোগ", "আমার কার্ড", "কার্ড সম্পাদনা করুন", "বাতিল করুন") }
    func test03() { runLocale("ca", "ca_ES", "Avui", "Connexions", "La meva targeta", "Edita la targeta", "Cancel·la") }
    func test04() { runLocale("cs", "cs_CZ", "dnes", "Spojení", "Moje karta", "Upravit kartu", "Zrušit") }
    func test05() { runLocale("da", "da_DK", "I dag", "Forbindelser", "Mit kort", "Rediger kort", "Annuller") }
    func test06() { runLocale("de", "de_DE", "Heute", "Kontakte", "Meine Karte", "Karte bearbeiten", "Abbrechen") }
    func test07() { runLocale("el", "el_GR", "Σήμερα", "Συνδέσεις", "Η κάρτα μου", "Επεξεργασία κάρτας", "Ακύρωση") }
    func test08() { runLocale("es", "es_ES", "Hoy", "Contactos", "Mi tarjeta", "Editar tarjeta", "Cancelar") }
    func test09() { runLocale("fi", "fi_FI", "Tänään", "Liitännät", "Minun korttini", "Muokkaa korttia", "Peruuta") }
    func test10() { runLocale("fr", "fr_FR", "Aujourd'hui", "Contacts", "Ma carte", "Modifier la carte", "Annuler") }
    func test11() { runLocale("gu", "gu_IN", "આજે", "જોડાણો", "મારું કાર્ડ", "કાર્ડ સંપાદિત કરો", "રદ કરો") }
    func test12() { runLocale("he", "he_IL", "היום", "חיבורים", "הכרטיס שלי", "ערוך כרטיס", "בטל") }
    func test13() { runLocale("hi", "hi_IN", "आज", "कनेक्शन", "मेरा कार्ड", "कार्ड संपादित करें", "रद्द करें") }
    func test14() { runLocale("hr", "hr_HR", "Danas", "Veze", "Moja karta", "Uredi karticu", "Odustani") }
    func test15() { runLocale("hu", "hu_HU", "Ma", "Kapcsolatok", "A kártyám", "Kártya szerkesztése", "Mégse") }
    func test16() { runLocale("id", "id_ID", "Hari ini", "Koneksi", "Kartu saya", "Sunting kartu", "Batalkan") }
    func test17() { runLocale("it", "it_IT", "Oggi", "Contatti", "Il mio biglietto", "Modifica scheda", "Annulla") }
    func test18() { runLocale("ja", "ja_JP", "今日", "人脈", "自分のカード", "カードを編集", "キャンセル") }
    func test19() { runLocale("kn", "kn_IN", "ಇಂದು", "ಸಂಪರ್ಕಗಳು", "ನನ್ನ ಕಾರ್ಡ್", "ಕಾರ್ಡ್ ಸಂಪಾದಿಸಿ", "ರದ್ದುಮಾಡಿ") }
    func test20() { runLocale("ko", "ko_KR", "오늘", "인맥", "내 카드", "카드 편집", "취소") }
    func test21() { runLocale("ml", "ml_IN", "ഇന്ന്", "കണക്ഷനുകൾ", "എൻ്റെ കാർഡ്", "കാർഡ് എഡിറ്റ് ചെയ്യുക", "റദ്ദാക്കുക") }
    func test22() { runLocale("mr", "mr_IN", "आज", "जोडण्या", "माझे कार्ड", "कार्ड संपादित करा", "रद्द करा") }
    func test23() { runLocale("ms", "ms_MY", "Hari ini", "Sambungan", "kad saya", "Edit kad", "Batal") }
    func test24() { runLocale("nl", "nl_NL", "Vandaag", "Contacten", "Mijn kaart", "Kaart bewerken", "Annuleren") }
    func test25() { runLocale("no", "no_NO", "I dag", "Tilkoblinger", "Mitt kort", "Rediger kort", "Avbryt") }
    func test26() { runLocale("or", "or_IN", "ଆଜି |", "ସଂଯୋଗଗୁଡ଼ିକ", "ମୋ କାର୍ଡ", "କାର୍ଡ ସଂପାଦନ କରନ୍ତୁ |", "ବାତିଲ୍ କରନ୍ତୁ |") }
    func test27() { runLocale("pa", "pa_IN", "ਅੱਜ", "ਕਨੈਕਸ਼ਨ", "ਮੇਰਾ ਕਾਰਡ", "ਕਾਰਡ ਦਾ ਸੰਪਾਦਨ ਕਰੋ", "ਰੱਦ ਕਰੋ") }
    func test28() { runLocale("pl", "pl_PL", "Dzisiaj", "Połączenia", "Moja karta", "Edytuj kartę", "Anuluj") }
    func test29() { runLocale("pt", "pt_BR", "Hoje", "Contatos", "Meu cartão", "Editar cartão", "Cancelar") }
    func test30() { runLocale("ro", "ro_RO", "Astăzi", "Conexiuni", "Cardul meu", "Editați cardul", "Anulează") }
    func test31() { runLocale("ru", "ru_RU", "Сегодня", "Соединения", "Моя карта", "Редактировать карточку", "Отмена") }
    func test32() { runLocale("sk", "sk_SK", "Dnes", "Spojenia", "Moja karta", "Upraviť kartu", "Zrušiť") }
    func test33() { runLocale("sl", "sl_SI", "Danes", "Povezave", "Moja kartica", "Uredi kartico", "Prekliči") }
    func test34() { runLocale("sv", "sv_SE", "Idag", "Anslutningar", "Mitt kort", "Redigera kort", "Avbryt") }
    func test35() { runLocale("ta", "ta_IN", "இன்று", "இணைப்புகள்", "எனது அட்டை", "அட்டையைத் திருத்தவும்", "ரத்து செய்") }
    func test36() { runLocale("te", "te_IN", "ఈరోజు", "కనెక్షన్లు", "నా కార్డ్", "కార్డ్ని సవరించండి", "రద్దు చేయి") }
    func test37() { runLocale("th", "th_TH", "วันนี้", "การเชื่อมต่อ", "บัตรของฉัน", "แก้ไขการ์ด", "ยกเลิก") }
    func test38() { runLocale("tr", "tr_TR", "Bugün", "Bağlantılar", "Kartım", "Kartı düzenle", "İptal") }
    func test39() { runLocale("uk", "uk_UA", "Сьогодні", "Зв'язки", "Моя картка", "Редагувати картку", "Скасувати") }
    func test40() { runLocale("ur", "ur_PK", "آج", "کنکشنز", "میرا کارڈ", "کارڈ میں ترمیم کریں۔", "منسوخ کریں۔") }
    func test41() { runLocale("vi", "vi_VN", "hôm nay", "Kết nối", "Thẻ của tôi", "Chỉnh sửa thẻ", "Hủy bỏ") }
    func test42() { runLocale("zh-Hans", "zh-Hans_CN", "今天", "联系人", "我的名片", "编辑名片", "取消") }
    func test43() { runLocale("zh-Hant", "zh-Hant_TW", "今天", "連接", "我的卡", "編輯卡", "取消") }
}
