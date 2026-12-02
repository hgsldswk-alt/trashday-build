import Foundation

enum Bunbetsu {
    struct Item: Identifiable {
        let id: String
        let en: String
        let zh: String
        let art: String
        let tip: String
    }

    static let items: [Item] = [
        .init(id: "生ごみ", en: "Food scraps", zh: "厨余", art: "burn", tip: "tip.drain"),
        .init(id: "ティッシュ", en: "Tissues", zh: "纸巾", art: "burn", tip: ""),
        .init(id: "紙おむつ", en: "Diapers", zh: "纸尿裤", art: "burn", tip: "tip.diaper"),
        .init(id: "汚れた紙", en: "Dirty paper", zh: "脏纸", art: "burn", tip: ""),
        .init(id: "割りばし", en: "Wooden chopsticks", zh: "一次性筷子", art: "burn", tip: ""),
        .init(id: "衣類（汚れ）", en: "Stained clothes", zh: "脏衣物", art: "burn", tip: ""),
        .init(id: "革製品", en: "Leather goods", zh: "皮革制品", art: "burn", tip: ""),
        .init(id: "落ち葉", en: "Fallen leaves", zh: "落叶", art: "burn", tip: ""),
        .init(id: "保冷剤", en: "Ice pack", zh: "保冷剂", art: "burn", tip: ""),
        .init(id: "写真", en: "Photos", zh: "照片", art: "burn", tip: ""),
        .init(id: "レシート", en: "Receipts", zh: "收据小票", art: "burn", tip: ""),
        .init(id: "ペットのフン", en: "Pet waste", zh: "宠物粪便", art: "burn", tip: ""),
        .init(id: "猫砂（紙）", en: "Paper cat litter", zh: "纸猫砂", art: "burn", tip: ""),
        .init(id: "ぬいぐるみ", en: "Stuffed toy", zh: "毛绒玩具", art: "burn", tip: ""),
        .init(id: "ゴム手袋", en: "Rubber gloves", zh: "橡胶手套", art: "burn", tip: ""),
        .init(id: "CD・DVD", en: "CDs & DVDs", zh: "光盘", art: "burn", tip: ""),
        .init(id: "使い捨てカイロ", en: "Hand warmers", zh: "暖宝宝", art: "burn", tip: ""),
        .init(id: "食用油", en: "Cooking oil", zh: "食用油", art: "burn", tip: "tip.oil"),
        .init(id: "お菓子の袋", en: "Snack bags", zh: "零食袋", art: "plastic", tip: "tip.rinse"),
        .init(id: "弁当容器", en: "Bento trays", zh: "便当盒", art: "plastic", tip: "tip.rinse"),
        .init(id: "卵のパック", en: "Egg cartons (plastic)", zh: "鸡蛋盒（塑料）", art: "plastic", tip: ""),
        .init(id: "トレイ", en: "Food trays", zh: "托盘", art: "plastic", tip: "tip.rinse"),
        .init(id: "レジ袋", en: "Plastic bags", zh: "塑料袋", art: "plastic", tip: ""),
        .init(id: "ラップ", en: "Plastic wrap", zh: "保鲜膜", art: "plastic", tip: ""),
        .init(id: "ペットボトルのキャップ", en: "Bottle caps", zh: "瓶盖", art: "plastic", tip: ""),
        .init(id: "ペットボトルのラベル", en: "Bottle labels", zh: "瓶身标签", art: "plastic", tip: ""),
        .init(id: "シャンプーの容器", en: "Shampoo bottles", zh: "洗发水瓶", art: "plastic", tip: "tip.rinse"),
        .init(id: "カップ麺の容器", en: "Cup noodle cups", zh: "泡面碗", art: "plastic", tip: "tip.rinse"),
        .init(id: "ヨーグルトのカップ", en: "Yogurt cups", zh: "酸奶杯", art: "plastic", tip: "tip.rinse"),
        .init(id: "発泡スチロール", en: "Styrofoam", zh: "泡沫塑料", art: "plastic", tip: ""),
        .init(id: "マヨネーズの容器", en: "Mayonnaise bottle", zh: "蛋黄酱瓶", art: "plastic", tip: "tip.rinse"),
        .init(id: "緩衝材", en: "Bubble wrap", zh: "气泡膜", art: "plastic", tip: ""),
        .init(id: "ペットボトル", en: "PET bottles", zh: "塑料饮料瓶", art: "pet", tip: "tip.pet"),
        .init(id: "醤油のペットボトル", en: "Soy sauce PET bottle", zh: "酱油塑料瓶", art: "pet", tip: "tip.pet"),
        .init(id: "飲料のびん", en: "Drink bottles (glass)", zh: "饮料玻璃瓶", art: "bottle", tip: "tip.rinse"),
        .init(id: "ジャムのびん", en: "Jam jars", zh: "果酱瓶", art: "bottle", tip: "tip.lid"),
        .init(id: "化粧品のびん", en: "Cosmetic bottles", zh: "化妆品玻璃瓶", art: "bottle", tip: "tip.rinse"),
        .init(id: "酒びん", en: "Liquor bottles", zh: "酒瓶", art: "bottle", tip: "tip.rinse"),
        .init(id: "飲料の缶", en: "Drink cans", zh: "饮料罐", art: "can", tip: "tip.rinse"),
        .init(id: "缶詰", en: "Tin cans", zh: "罐头", art: "can", tip: "tip.rinse"),
        .init(id: "スプレー缶", en: "Spray cans", zh: "喷雾罐", art: "can", tip: "tip.spray"),
        .init(id: "カセットボンベ", en: "Gas canisters", zh: "卡式气罐", art: "can", tip: "tip.spray"),
        .init(id: "お菓子の缶", en: "Cookie tins", zh: "饼干铁盒", art: "can", tip: ""),
        .init(id: "新聞", en: "Newspapers", zh: "报纸", art: "paper", tip: "tip.tie"),
        .init(id: "雑誌", en: "Magazines", zh: "杂志", art: "paper", tip: "tip.tie"),
        .init(id: "段ボール", en: "Cardboard", zh: "纸箱", art: "paper", tip: "tip.flat"),
        .init(id: "牛乳パック", en: "Milk cartons", zh: "牛奶盒", art: "paper", tip: "tip.carton"),
        .init(id: "紙袋", en: "Paper bags", zh: "纸袋", art: "paper", tip: ""),
        .init(id: "お菓子の箱", en: "Snack boxes", zh: "点心纸盒", art: "paper", tip: "tip.flat"),
        .init(id: "チラシ", en: "Flyers", zh: "传单", art: "paper", tip: "tip.tie"),
        .init(id: "本", en: "Books", zh: "书", art: "paper", tip: "tip.tie"),
        .init(id: "トイレットペーパーの芯", en: "Toilet paper rolls", zh: "卷纸芯", art: "paper", tip: ""),
        .init(id: "封筒", en: "Envelopes", zh: "信封", art: "paper", tip: ""),
        .init(id: "電球", en: "Light bulbs", zh: "灯泡", art: "nonburn", tip: "tip.wrap"),
        .init(id: "蛍光灯", en: "Fluorescent tubes", zh: "荧光灯管", art: "nonburn", tip: "tip.city"),
        .init(id: "陶器・茶わん", en: "Ceramics, bowls", zh: "陶瓷碗", art: "nonburn", tip: "tip.wrap"),
        .init(id: "ガラス（割れた）", en: "Broken glass", zh: "碎玻璃", art: "nonburn", tip: "tip.wrap"),
        .init(id: "鍋・フライパン", en: "Pots & pans", zh: "锅", art: "nonburn", tip: ""),
        .init(id: "傘", en: "Umbrellas", zh: "雨伞", art: "nonburn", tip: ""),
        .init(id: "乾電池", en: "Batteries", zh: "干电池", art: "nonburn", tip: "tip.city"),
        .init(id: "ドライヤー", en: "Hair dryer", zh: "吹风机", art: "nonburn", tip: ""),
        .init(id: "アイロン", en: "Iron", zh: "熨斗", art: "nonburn", tip: ""),
        .init(id: "包丁", en: "Kitchen knife", zh: "菜刀", art: "nonburn", tip: "tip.wrap"),
        .init(id: "ハンガー（金属）", en: "Metal hangers", zh: "金属衣架", art: "nonburn", tip: ""),
        .init(id: "化粧品（中身入り）", en: "Makeup compacts", zh: "化妆品（有剩余）", art: "nonburn", tip: ""),
        .init(id: "モバイルバッテリー", en: "Power bank", zh: "充电宝", art: "nonburn", tip: "tip.lithium"),
        .init(id: "小型家電", en: "Small electronics", zh: "小家电", art: "nonburn", tip: "tip.city"),
        .init(id: "布団", en: "Futon", zh: "被褥", art: "bulky", tip: "tip.bulky"),
        .init(id: "椅子", en: "Chair", zh: "椅子", art: "bulky", tip: "tip.bulky"),
        .init(id: "机", en: "Desk", zh: "桌子", art: "bulky", tip: "tip.bulky"),
        .init(id: "自転車", en: "Bicycle", zh: "自行车", art: "bulky", tip: "tip.bulky"),
        .init(id: "カーペット", en: "Carpet", zh: "地毯", art: "bulky", tip: "tip.bulky"),
        .init(id: "電子レンジ", en: "Microwave", zh: "微波炉", art: "bulky", tip: "tip.bulky"),
        .init(id: "掃除機", en: "Vacuum cleaner", zh: "吸尘器", art: "bulky", tip: "tip.bulky"),
        .init(id: "スーツケース", en: "Suitcase", zh: "行李箱", art: "bulky", tip: "tip.bulky"),
        .init(id: "カラーボックス", en: "Shelf unit", zh: "收纳柜", art: "bulky", tip: "tip.bulky"),
        .init(id: "テレビ・冷蔵庫・洗濯機・エアコン", en: "TV, fridge, washer, AC", zh: "电视冰箱洗衣机空调", art: "bulky", tip: "tip.kaden"),
        .init(id: "パソコン", en: "Computer", zh: "电脑", art: "bulky", tip: "tip.pc"),
    ]

    static func search(_ q: String) -> [Item] {
        let k = q.trimmingCharacters(in: .whitespaces).lowercased()
        guard !k.isEmpty else { return [] }
        return items.filter { $0.id.lowercased().contains(k) || $0.en.lowercased().contains(k) || $0.zh.contains(k) }
    }
}
