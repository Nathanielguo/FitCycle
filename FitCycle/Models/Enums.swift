import Foundation

enum FitCycleLocalization {
    private static var preferredLanguageIdentifier: String? {
        let appLanguage = UserDefaults.standard.string(forKey: "app_language")
        if appLanguage == "en" { return "en" }
        if appLanguage == "zh-Hans" { return "zh-Hans" }
        return nil
    }

    private static var preferredBundle: Bundle {
        guard let identifier = preferredLanguageIdentifier,
              let path = Bundle.main.path(forResource: identifier, ofType: "lproj"),
              let bundle = Bundle(path: path) else {
            return .main
        }
        return bundle
    }

    static var preferredLocale: Locale {
        let appLanguage = UserDefaults.standard.string(forKey: "app_language")
        if appLanguage == "en" { return Locale(identifier: "en") }
        if appLanguage == "zh-Hans" { return Locale(identifier: "zh_Hans") }
        return .autoupdatingCurrent
    }

    static var prefersEnglish: Bool {
        let appLanguage = UserDefaults.standard.string(forKey: "app_language")
        if appLanguage == "en" { return true }
        if appLanguage == "zh-Hans" { return false }
        return Locale.autoupdatingCurrent.language.languageCode?.identifier == "en"
    }

    static func string(_ key: String) -> String {
        preferredBundle.localizedString(forKey: key, value: key, table: "Localizable")
    }

    static func formattedMonthDay(_ date: Date, includeYear: Bool = false) -> String {
        let formatter = DateFormatter()
        formatter.locale = preferredLocale
        formatter.setLocalizedDateFormatFromTemplate(includeYear ? "yMMMd" : "MMMd")
        return formatter.string(from: date)
    }

    static func foodUnitLabel(_ raw: String) -> String {
        guard prefersEnglish else { return raw }
        var result = raw
        let replacements = [
            ("约", "about "),
            ("可食部", " edible portion"),
            ("带壳", " with shell"),
            ("含酱", " incl. sauce"),
            ("不含饭", " no rice"),
            ("冲泡", " prepared"),
            ("泡发", " rehydrated"),
            ("小碟", " small plate"),
            ("干", " dry"),
            ("熟", " cooked"),
            ("小", "small "),
            ("中", "medium "),
            ("大", "large "),
            ("人份", " serving"),
            ("个", " pc"),
            ("只", " pc"),
            ("颗", " pcs"),
            ("串", " skewer"),
            ("份", " serving"),
            ("勺", " scoop"),
            ("包", " pack"),
            ("块", " piece"),
            ("套", " set"),
            ("张", " sheet"),
            ("支", " stick"),
            ("束", " bunch"),
            ("条", " piece"),
            ("杯", " cup"),
            ("根", " piece"),
            ("段", " piece"),
            ("汤匙", " tbsp"),
            ("片", " slice"),
            ("碗", " bowl"),
            ("瓶", " bottle"),
            ("罐", " can"),
            ("盒", " carton"),
            ("件", " pcs"),
            ("蒸饺", "dumplings"),
            ("拌面", "noodles"),
            ("薯条", "fries"),
            ("可乐", "cola")
        ]
        for (source, target) in replacements {
            result = result.replacingOccurrences(of: source, with: target)
        }
        return result
            .replacingOccurrences(of: "（", with: "(")
            .replacingOccurrences(of: "）", with: ")")
            .replacingOccurrences(of: "，", with: ", ")
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    static func foodNameLabel(_ raw: String) -> String {
        guard prefersEnglish else { return raw }
        var result = raw
        let replacements = [
            ("McDonalds", "McDonald's"),
            ("regional delivery", "regional delivery"),
            ("巨无霸", "Big Mac"),
            ("安格斯厚牛芝士堡", "Angus beef cheeseburger"),
            ("麦香鱼", "Filet-O-Fish"),
            ("麦香鸡", "McChicken"),
            ("不素之霸双层牛堡", "double beef burger"),
            ("培根蔬萃双层牛堡", "bacon veggie double beef burger"),
            ("脆汁鸡腿堡", "crispy chicken thigh burger"),
            ("原味板烧鸡腿堡", "grilled chicken thigh burger"),
            ("麦麦脆汁鸡胸", "crispy chicken breast"),
            ("麦乐鸡10块", "10 pc McNuggets"),
            ("麦乐鸡5块", "5 pc McNuggets"),
            ("中薯条", "medium fries"),
            ("大薯条", "large fries"),
            ("薯饼", "hash brown"),
            ("菠萝派", "pineapple pie"),
            ("香芋派", "taro pie"),
            ("奥利奥麦旋风", "Oreo McFlurry"),
            ("草莓新地", "strawberry sundae"),
            ("圆筒冰淇淋", "soft serve cone"),
            ("猪柳蛋麦满分", "sausage egg McMuffin"),
            ("猪柳麦满分", "sausage McMuffin"),
            ("培根蛋麦满分", "bacon egg McMuffin"),
            ("吉士蛋堡", "cheese egg burger"),
            ("火腿扒麦满分", "ham McMuffin"),
            ("麦咖啡卡布奇诺中杯", "McCafe medium cappuccino"),
            ("麦咖啡摩卡中杯", "McCafe medium mocha"),
            ("麦咖啡拿铁中杯", "McCafe medium latte"),
            ("零度可乐中杯", "medium Coke Zero"),
            ("无糖可乐中杯", "medium zero-sugar cola"),
            ("可乐中杯", "medium cola"),
            ("玉米杯", "corn cup"),
            ("凯撒鸡肉沙拉", "chicken Caesar salad"),
            ("新奥尔良烤鸡腿堡", "New Orleans grilled chicken burger"),
            ("香辣鸡翅2块", "2 pc spicy chicken wings"),
            ("新奥尔良烤翅2块", "2 pc New Orleans grilled wings"),
            ("热辣香骨鸡", "spicy bone-in chicken"),
            ("黄金鸡块5块", "5 pc chicken nuggets"),
            ("鸡米花小份", "small popcorn chicken"),
            ("鸡米花大份", "large popcorn chicken"),
            ("双皮奶蛋挞", "double-skin milk egg tart"),
            ("经典土豆泥", "classic mashed potato"),
            ("帕尼尼培根蛋", "bacon egg panini"),
            ("芝士鸡肉帕尼尼", "chicken cheese panini"),
            ("皮蛋瘦肉粥", "preserved egg pork congee"),
            ("香菇鸡肉粥", "mushroom chicken congee"),
            ("安心油条", "fried dough stick"),
            ("豆浆甜", "sweet soy milk"),
            ("美式咖啡", "Americano"),
            ("拿铁咖啡", "latte"),
            ("九珍果汁饮料", "mixed fruit drink"),
            ("川香燃辣鸡腿堡", "Sichuan spicy chicken burger"),
            ("榴莲芝士鸡腿堡", "durian cheese chicken burger"),
            ("肯德基饭桶单人", "single rice bucket"),
            ("照烧鸡腿饭", "teriyaki chicken rice"),
            ("川香鸡柳饭", "Sichuan chicken fillet rice"),
            ("老北京卷双拼桶", "Beijing wrap combo bucket"),
            ("牛肉芝士可颂", "beef cheese croissant"),
            ("鸡肉芝士帕尼尼", "chicken cheese panini"),
            ("金枪鱼帕尼尼", "tuna panini"),
            ("烟熏鸡肉卷", "smoked chicken wrap"),
            ("凯撒鸡肉卷", "chicken Caesar wrap"),
            ("蓝莓麦芬", "blueberry muffin"),
            ("巧克力麦芬", "chocolate muffin"),
            ("纽约芝士蛋糕", "New York cheesecake"),
            ("提拉米苏蛋糕", "tiramisu cake"),
            ("红丝绒蛋糕", "red velvet cake"),
            ("抹茶红豆蛋糕", "matcha red bean cake"),
            ("肉桂卷", "cinnamon roll"),
            ("巧克力可颂", "chocolate croissant"),
            ("原味可颂", "plain croissant"),
            ("全麦贝果", "whole wheat bagel"),
            ("火鸡火腿三明治", "turkey ham sandwich"),
            ("牛油果鸡蛋三明治", "avocado egg sandwich"),
            ("鸡胸肉沙拉", "chicken breast salad"),
            ("谷物酸奶杯", "grain yogurt cup"),
            ("奥利奥芝士蛋糕", "Oreo cheesecake"),
            ("榛果巧克力蛋糕", "hazelnut chocolate cake"),
            ("法式焦糖布丁", "creme caramel"),
            ("培根蛋堡", "bacon egg burger"),
            ("蔬菜蛋白卷", "vegetable egg white wrap"),
            ("香肠蛋堡", "sausage egg burger"),
            ("牛肉千层面", "beef lasagna"),
            ("鸡肉意面", "chicken pasta"),
            ("芝士火腿吐司", "cheese ham toast"),
            ("松露火腿可颂", "truffle ham croissant"),
            ("火锅牛肉卷盘", "hotpot beef roll plate"),
            ("火锅羊肉卷盘", "hotpot lamb roll plate"),
            ("火锅虾滑盘", "hotpot shrimp paste plate"),
            ("火锅丸子拼盘", "hotpot meatball platter"),
            ("火锅蔬菜拼盘", "hotpot vegetable platter"),
            ("麻辣烫自选荤素碗", "custom malatang bowl"),
            ("烤肉五花肉盘", "grilled pork belly plate"),
            ("烤肉肥牛盘", "grilled beef plate"),
            ("烤肉鸡腿肉盘", "grilled chicken thigh plate"),
            ("烤肉培根金针菇", "bacon enoki grill plate"),
            ("烤肉蔬菜拼盘", "grilled vegetable platter"),
            ("日料寿司10枚", "10 pc sushi"),
            ("三文鱼刺身10片", "10 slices salmon sashimi"),
            ("金枪鱼刺身8片", "8 slices tuna sashimi"),
            ("甜虾刺身8只", "8 pc sweet shrimp sashimi"),
            ("炸虾天妇罗4只", "4 pc shrimp tempura"),
            ("鳗鱼饭小碗", "small eel rice bowl"),
            ("拉面小碗", "small ramen bowl"),
            ("牛排150g", "150 g steak"),
            ("羊排150g", "150 g lamb chops"),
            ("烤鸡翅4只", "4 grilled chicken wings"),
            ("烤肠2根", "2 grilled sausages"),
            ("披萨2片", "2 slices pizza"),
            ("奶油意面", "cream pasta"),
            ("番茄肉酱意面", "tomato meat sauce pasta"),
            ("炸鸡块6块", "6 pc fried chicken"),
            ("薯条一盘", "plate of fries"),
            ("炸鱿鱼圈", "fried squid rings"),
            ("海鲜蒸贝类盘", "steamed shellfish plate"),
            ("蒜蓉粉丝扇贝4只", "4 garlic vermicelli scallops"),
            ("小龙虾10只", "10 crayfish"),
            ("蒸螃蟹1只", "steamed crab"),
            ("烧腊拼盘", "roast meat platter"),
            ("叉烧烧鸭饭小份", "small char siu roast duck rice"),
            ("咖喱牛腩小份", "small curry beef brisket"),
            ("黄焖鸡小份", "small braised chicken"),
            ("宫保鸡丁小份", "small kung pao chicken"),
            ("水煮牛肉小份", "small boiled beef in chili oil"),
            ("麻婆豆腐小份", "small mapo tofu"),
            ("炒饭一碗", "bowl of fried rice"),
            ("炒面一盘", "plate of fried noodles"),
            ("白米饭一碗", "bowl of white rice"),
            ("粥品一碗", "bowl of congee"),
            ("沙拉含千岛酱", "salad with Thousand Island dressing"),
            ("鸡胸沙拉", "chicken breast salad"),
            ("水果盘", "fruit plate"),
            ("西瓜盘", "watermelon plate"),
            ("哈密瓜盘", "hami melon plate"),
            ("冰淇淋两球", "2 scoops ice cream"),
            ("小蛋糕拼盘", "mini cake platter"),
            ("提拉米苏小块", "small tiramisu"),
            ("布丁两杯", "2 cups pudding"),
            ("蛋挞2只", "2 egg tarts"),
            ("榴莲酥2个", "2 durian pastries"),
            ("奶茶一杯", "cup of milk tea"),
            ("可乐一杯", "cup of cola"),
            ("橙汁一杯", "cup of orange juice"),
            ("啤酒一杯", "cup of beer"),
            ("自选烤肉中等份", "medium custom grilled meat"),
            ("自选火锅中等份", "medium custom hotpot"),
            ("自选日料中等份", "medium custom Japanese meal"),
            ("自选海鲜中等份", "medium custom seafood"),
            ("自选西餐中等份", "medium custom western meal"),
            ("自选甜品中等份", "medium custom dessert"),
            ("自选中餐热菜盘", "custom Chinese hot dish plate"),
            ("自选凉菜盘", "custom cold dish plate"),
            ("自选烧烤夜宵盘", "custom late-night barbecue plate"),
            ("自选轻食盘", "custom light meal plate"),
            ("高蛋白健身盘", "high-protein fitness plate"),
            ("高碳水主食盘", "high-carb staple plate"),
            ("高油脂烤肉盘", "high-fat grilled meat plate"),
            ("儿童炸物盘", "kids fried food plate"),
            ("早午餐全餐", "full brunch plate"),
            ("中式早餐盘", "Chinese breakfast plate"),
            ("西式早餐盘", "western breakfast plate"),
            ("宵夜综合盘", "late-night mixed plate"),
            ("红油抄手", "chili oil wontons"),
            ("甜水面", "sweet water noodles"),
            ("肥肠粉", "intestine rice noodles"),
            ("钵钵鸡", "bobo chicken"),
            ("冒菜牛肉", "maocai beef"),
            ("串串香小份", "small skewers hotpot"),
            ("火锅毛肚鸭肠", "hotpot tripe and duck intestine"),
            ("蛋烘糕", "egg pancake"),
            ("冰粉糍粑", "ice jelly with glutinous rice cake"),
            ("红糖糍粑", "brown sugar rice cake"),
            ("成都", "Chengdu"),
            ("自贡", "Zigong"),
            ("乐山", "Leshan"),
            ("宜宾", "Yibin"),
            ("泸州", "Luzhou"),
            ("内江", "Neijiang"),
            ("绵阳", "Mianyang"),
            ("重庆", "Chongqing"),
            ("武汉", "Wuhan"),
            ("长沙", "Changsha"),
            ("广州", "Guangzhou"),
            ("潮汕", "Chaoshan"),
            ("顺德", "Shunde"),
            ("杭州", "Hangzhou"),
            ("南京", "Nanjing"),
            ("上海", "Shanghai"),
            ("西安", "Xian"),
            ("兰州", "Lanzhou"),
            ("沈阳", "Shenyang"),
            ("哈尔滨", "Harbin"),
            ("昆明", "Kunming"),
            ("北京", "Beijing"),
            ("天津", "Tianjin"),
            ("小笼包", "soup dumplings"),
            ("冷吃兔", "spicy cold rabbit"),
            ("鲜锅兔", "rabbit hotpot"),
            ("富顺豆花饭", "Fushun tofu pudding rice"),
            ("火爆腰花", "stir-fried pork kidney"),
            ("小煎鸡", "pan-fried chicken"),
            ("仔姜鸭", "young ginger duck"),
            ("跳水蛙", "spicy frog"),
            ("盐帮牛肉", "Yanbang beef"),
            ("蘸水菜", "vegetables with dipping sauce"),
            ("甜皮鸭", "sweet-skin duck"),
            ("跷脚牛肉", "Qiaojiao beef soup"),
            ("豆腐脑", "tofu pudding"),
            ("咔饼夹牛肉", "flatbread with beef"),
            ("油炸串串", "fried skewers"),
            ("烧烤拼盘", "barbecue platter"),
            ("叶儿粑", "leaf-wrapped rice cake"),
            ("牛肉豆花饭", "beef tofu pudding rice"),
            ("燃面", "burning noodles"),
            ("李庄白肉", "Lizhuang sliced pork"),
            ("芽菜扣肉饭", "preserved greens pork rice"),
            ("双河凉糕", "Shuanghe cold rice cake"),
            ("南溪豆腐干", "Nanxi dried tofu"),
            ("宜宾烧烤", "Yibin barbecue"),
            ("酸菜豆花饭", "pickled cabbage tofu rice"),
            ("口蘑面", "mushroom noodles"),
            ("肥肠面", "intestine noodles"),
            ("红桥猪儿粑", "Hongqiao rice dumplings"),
            ("重庆小面", "Chongqing noodles"),
            ("酸辣粉", "hot and sour glass noodles"),
            ("毛血旺", "spicy blood curd stew"),
            ("辣子鸡", "spicy diced chicken"),
            ("水煮鱼", "boiled fish in chili oil"),
            ("豆花饭", "tofu pudding rice"),
            ("鸡公煲", "chicken hotpot"),
            ("火锅单人份", "single hotpot serving"),
            ("烤鱼单人份", "single grilled fish serving"),
            ("黔江鸡杂", "Qianjiang chicken giblets"),
            ("热干面", "hot dry noodles"),
            ("三鲜豆皮", "three-delicacy tofu skin"),
            ("糊汤粉", "peppery fish soup noodles"),
            ("鸭脖", "duck neck"),
            ("武昌鱼", "Wuchang fish"),
            ("排骨藕汤", "pork rib lotus root soup"),
            ("面窝", "fried rice doughnut"),
            ("烧梅", "shaomai"),
            ("牛肉粉", "beef rice noodles"),
            ("豆丝炒腊肉", "bean-sheet fried bacon"),
            ("小炒黄牛肉盖饭", "stir-fried beef rice bowl"),
            ("剁椒鱼头", "fish head with chopped chili"),
            ("臭豆腐", "stinky tofu"),
            ("糖油粑粑", "sweet fried rice cake"),
            ("口味虾", "spicy crayfish"),
            ("辣椒炒肉盖饭", "chili pork rice bowl"),
            ("擂辣椒皮蛋", "mashed chili with preserved egg"),
            ("米粉牛肉码", "rice noodles with beef topping"),
            ("香干炒肉", "dried tofu fried pork"),
            ("小炒鸡", "stir-fried chicken"),
            ("烧鸭饭", "roast duck rice"),
            ("叉烧饭", "char siu rice"),
            ("白切鸡饭", "poached chicken rice"),
            ("肠粉", "rice noodle rolls"),
            ("艇仔粥", "boat congee"),
            ("云吞面", "wonton noodles"),
            ("干炒牛河", "dry-fried beef chow fun"),
            ("虾饺", "shrimp dumplings"),
            ("豉汁排骨饭", "black bean pork rib rice"),
            ("萝卜糕", "turnip cake"),
            ("牛肉丸粿条汤", "beef ball kway teow soup"),
            ("牛肉火锅单人份", "single beef hotpot serving"),
            ("卤鹅饭", "braised goose rice"),
            ("蚝烙", "oyster omelet"),
            ("砂锅粥", "claypot congee"),
            ("粿汁", "kway chap"),
            ("反沙芋头", "sugar-coated taro"),
            ("鱼丸汤粉", "fish ball noodle soup"),
            ("牛肉粿条干拌", "dry beef kway teow"),
            ("双皮奶", "double-skin milk pudding"),
            ("顺德鱼生小份", "small Shunde raw fish"),
            ("均安蒸猪", "Junan steamed pork"),
            ("陈村粉", "Chencun rice noodles"),
            ("大良炒牛奶", "Daliang fried milk"),
            ("伦教糕", "Lunjiao rice cake"),
            ("煎酿三宝", "stuffed three treasures"),
            ("桑拿鸡", "steam-pot chicken"),
            ("鱼皮角汤", "fish skin dumpling soup"),
            ("顺德烧鹅饭", "Shunde roast goose rice"),
            ("东坡肉饭", "Dongpo pork rice"),
            ("西湖醋鱼", "West Lake vinegar fish"),
            ("龙井虾仁", "Longjing shrimp"),
            ("片儿川", "Pian'erchuan noodles"),
            ("葱包桧", "scallion pancake wrap"),
            ("宋嫂鱼羹", "Sister Song fish soup"),
            ("干炸响铃", "fried tofu skin rolls"),
            ("笋干老鸭煲", "dried bamboo shoot duck stew"),
            ("虾爆鳝面", "shrimp and eel noodles"),
            ("鸭血粉丝汤", "duck blood vermicelli soup"),
            ("盐水鸭", "salted duck"),
            ("南京烤鸭饭", "Nanjing roast duck rice"),
            ("牛肉锅贴", "beef potstickers"),
            ("皮肚面", "pork rind noodles"),
            ("赤豆元宵", "red bean glutinous rice balls"),
            ("桂花糖芋苗", "osmanthus taro dessert"),
            ("梅花糕", "plum blossom cake"),
            ("六合猪头肉", "Liuhe pork head meat"),
            ("生煎包", "pan-fried buns"),
            ("排骨年糕", "pork rib rice cake"),
            ("葱油拌面", "scallion oil noodles"),
            ("本帮红烧肉饭", "Shanghai braised pork rice"),
            ("油爆虾", "stir-fried shrimp"),
            ("八宝辣酱饭", "eight-treasure chili sauce rice"),
            ("上海菜饭", "Shanghai vegetable rice"),
            ("粢饭团", "sticky rice roll"),
            ("鲜肉月饼", "savory pork mooncake"),
            ("肉夹馍", "roujiamo"),
            ("羊肉泡馍", "lamb paomo"),
            ("凉皮", "cold skin noodles"),
            ("臊子面", "saozi noodles"),
            ("葫芦头泡馍", "hulutou paomo"),
            ("甑糕", "steamed glutinous rice cake"),
            ("腊汁肉夹馍套餐", "roujiamo combo"),
            ("胡辣汤", "spicy pepper soup"),
            ("烤肉拌饭", "grilled meat rice bowl"),
            ("兰州牛肉面", "Lanzhou beef noodles"),
            ("手抓羊肉", "hand-grabbed lamb"),
            ("灰豆子", "sweet gray peas"),
            ("酿皮", "liangpi noodles"),
            ("牛肉面加肉加蛋", "beef noodles with extra beef and egg"),
            ("甜醅子", "sweet fermented wheat"),
            ("烤羊肉串份", "lamb skewers serving"),
            ("浆水面", "sour broth noodles"),
            ("锅包肉饭", "guobaorou rice"),
            ("鸡架", "chicken frame"),
            ("熘肉段", "fried pork strips"),
            ("东北乱炖", "northeast mixed stew"),
            ("酸菜白肉", "pickled cabbage pork"),
            ("烤冷面", "grilled cold noodles"),
            ("冷面", "cold noodles"),
            ("老边饺子", "Laobian dumplings"),
            ("筋头巴脑锅", "beef tendon stew pot"),
            ("东北盒饭红烧肉", "northeast braised pork boxed meal"),
            ("红肠", "red sausage"),
            ("锅包肉", "guobaorou"),
            ("杀猪菜", "pork and sauerkraut stew"),
            ("得莫利炖鱼", "Demoli fish stew"),
            ("大列巴", "Russian-style bread"),
            ("俄式炖牛肉", "Russian-style beef stew"),
            ("酸菜馅饺子", "pickled cabbage dumplings"),
            ("马迭尔冰棍", "Madieer ice pop"),
            ("酱骨架", "soy-braised pork bones"),
            ("过桥米线", "crossing-the-bridge rice noodles"),
            ("小锅米线", "small-pot rice noodles"),
            ("汽锅鸡", "steam-pot chicken"),
            ("破酥包", "flaky bun"),
            ("烧饵块", "grilled rice cake"),
            ("豆花米线", "tofu pudding rice noodles"),
            ("炸洋芋", "fried potatoes"),
            ("野生菌炒饭", "wild mushroom fried rice"),
            ("玫瑰鲜花饼", "rose flower pastry"),
            ("傣味柠檬鸡饭", "Dai lemon chicken rice"),
            ("炸酱面", "zhajiang noodles"),
            ("卤煮火烧", "Beijing offal stew"),
            ("北京烤鸭卷", "Peking duck wrap"),
            ("门钉肉饼", "meat pie"),
            ("驴打滚", "glutinous rice roll"),
            ("炒肝", "stewed liver"),
            ("豆汁焦圈套餐", "mung bean drink fried ring combo"),
            ("爆肚", "quick-boiled tripe"),
            ("羊蝎子单人锅", "single lamb spine hotpot"),
            ("京酱肉丝饭", "shredded pork in sweet bean sauce rice"),
            ("煎饼果子", "jianbing"),
            ("锅巴菜", "guoba vegetable stew"),
            ("狗不理包子", "Goubuli buns"),
            ("耳朵眼炸糕", "Erdouyan fried rice cake"),
            ("麻花小份", "small fried dough twist"),
            ("老爆三盖饭", "laobaosan rice bowl"),
            ("罾蹦鲤鱼", "fried carp"),
            ("天津包子套餐", "Tianjin bun combo"),
            ("牛肉烧饼", "beef sesame flatbread"),
            ("素卷圈", "vegetarian roll")
        ]
        for (source, target) in replacements.sorted(by: { $0.0.count > $1.0.count }) {
            result = result.replacingOccurrences(of: source, with: target)
        }
        result = result
            .replacingOccurrences(of: "（", with: "(")
            .replacingOccurrences(of: "）", with: ")")
            .replacingOccurrences(of: "，", with: ", ")
            .replacingOccurrences(of: " - ", with: " - ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        result = removingHanCharacters(from: result)
        while result.contains("  ") {
            result = result.replacingOccurrences(of: "  ", with: " ")
        }
        result = result
            .replacingOccurrences(of: " - - ", with: " - ")
            .replacingOccurrences(of: " -", with: "")
            .trimmingCharacters(in: CharacterSet(charactersIn: " -").union(.whitespacesAndNewlines))
        return result.isEmpty ? "Food item" : result
    }

    private static func removingHanCharacters(from value: String) -> String {
        let scalars = value.unicodeScalars.filter { scalar in
            scalar.value < 0x4E00 || scalar.value > 0x9FFF
        }
        return String(String.UnicodeScalarView(scalars))
    }
}

enum Gender: String, Codable {
    case male, female
}

enum ActivityLevel: String, Codable, CaseIterable {
    case sedentary, light, moderate, active

    var coefficient: Double {
        switch self {
        case .sedentary: return 1.2
        case .light:     return 1.375
        case .moderate:  return 1.55
        case .active:    return 1.725
        }
    }
}

enum UnitSystem: String, Codable {
    case metric, imperial
}

enum WeightDisplayUnit: String, Codable, CaseIterable {
    case kilogram
    case jin

    var title: String {
        switch self {
        case .kilogram: return FitCycleLocalization.string("公斤")
        case .jin:      return FitCycleLocalization.string("斤")
        }
    }

    var symbol: String {
        switch self {
        case .kilogram: return "kg"
        case .jin:      return FitCycleLocalization.string("斤")
        }
    }

    var range: ClosedRange<Double> {
        switch self {
        case .kilogram: return 20...300
        case .jin:      return 40...600
        }
    }

    var step: Double {
        switch self {
        case .kilogram: return 0.1
        case .jin:      return 0.2
        }
    }

    func displayValue(fromKg kg: Double) -> Double {
        switch self {
        case .kilogram: return kg
        case .jin:      return kg * 2
        }
    }

    func kgValue(fromDisplayValue value: Double) -> Double {
        switch self {
        case .kilogram: return value
        case .jin:      return value / 2
        }
    }

    func formatted(kg: Double) -> String {
        String(format: "%.1f %@", displayValue(fromKg: kg), symbol)
    }
}

enum AppearanceMode: String, Codable {
    case system, light, dark
}

enum AppLanguage: String, Codable {
    case zhHans, en
}

enum PlanDuration: String, Codable, CaseIterable {
    case d7, d14, d21, m1, m3, m6, m12

    var days: Int {
        switch self {
        case .d7:  return 7
        case .d14: return 14
        case .d21: return 21
        case .m1:  return 30
        case .m3:  return 90
        case .m6:  return 180
        case .m12: return 365
        }
    }
}

enum PlanStatus: String, Codable {
    case active, completed, abandoned
}

enum MealType: String, Codable, CaseIterable {
    case breakfast, lunch, dinner, snack

    var displayName: String {
        switch self {
        case .breakfast: return FitCycleLocalization.string("早餐")
        case .lunch:     return FitCycleLocalization.string("午餐")
        case .dinner:    return FitCycleLocalization.string("晚餐")
        case .snack:     return FitCycleLocalization.string("加餐")
        }
    }

    var icon: String {
        switch self {
        case .breakfast: return "sunrise.fill"
        case .lunch:     return "sun.max.fill"
        case .dinner:    return "moon.fill"
        case .snack:     return "popcorn.fill"
        }
    }
}

// Shared source enum — union of all entry source cases
enum EntrySource: String, Codable {
    case builtin, custom, healthKit, manual
}

enum IFMode: String, Codable {
    case none, sixteenEight, twentyFour
}

enum MilestoneType: String, Codable, CaseIterable {
    // First-time events
    case firstLog
    case firstExercise
    case firstWeight
    case activeDay      // first day with both food + exercise records
    case allMeals       // first day recording all 4 meal types

    // Weight-loss progress (%)
    case progress1, progress3, progress5, progress10, progress25, progress50, progress75, progress90, progress100

    // Consecutive-day streaks
    case streak3, streak7, streak14, streak21, streak30, streak50, streak60, streak90, streak100

    // Total food-entry counts
    case logs10, logs50, logs100, logs200, logs365, logs500, logs1000

    // Total exercise-session counts
    case exercise5, exercise20, exercise50, exercise100, exercise200

    // Absolute weight lost (kg — based on historical max vs current, spans multiple cycles)
    case weightLoss1, weightLoss2, weightLoss3, weightLoss5, weightLoss7, weightLoss10
    case weightLoss15, weightLoss20, weightLoss30, weightLoss40, weightLoss50

    // Diet habits
    case earlyBreakfast3    // 3+ distinct days with breakfast logged before 9 am
    case earlyBreakfast7    // 7+ distinct days with breakfast logged before 9 am
    case perfectDay         // one day with breakfast + lunch + dinner + exercise + weight all logged

    // Exercise variety & frequency
    case exerciseVariety3   // 3+ different exercise types tried
    case exerciseVariety5   // 5+ different exercise types tried
    case weeklyActive       // 3+ exercise days in any calendar week

    // Data completeness
    case dataFullWeek       // every day of a calendar week has at least one record
    case dataFullMonth      // 30+ consecutive days with at least one record

    // Cycle milestones
    case cycleComplete      // first plan ever completed
    case secondCycle        // started a second plan cycle
    case thirdCycle         // started a third plan cycle
}
