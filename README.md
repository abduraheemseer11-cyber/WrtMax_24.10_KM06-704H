# WrtMax firmware (ImmortalWrt 24.10 ImageBuilder)

## اقرأ هذا قبل الفلاش

هذا المستودع يبني صورة لجهاز **Dongwon DW02-412H** (المباع باسم KT GiGA WiFi home)،
بمعالج **Qualcomm QCA9557** (ath79/nand).

لا يوجد في ImmortalWrt 24.10 بروفايل باسم `KM06-704H`. وتشير مصادر عامة إلى أن
KM06-704H جهاز مختلف بمعالج **MediaTek MT7621**:

- https://www.anywlan.com/thread-446742-1-1.html
- https://forum.openwrt.org/t/wan-port-unresponsive-on-giga-wifi-km06-704h-custom-firmware/203387

(وصفحة https://en.namu.wiki/w/KT%20%EC%99%80%EC%9D%B4%ED%8C%8C%EC%9D%B4%20%ED%99%88
تذكر Qualcomm، فالمصادر متعارضة.)

**افتح الجهاز واقرأ المكتوب على شريحة المعالج.** إن كانت MT7621 فلا تفلش هذه الصورة:
قد يتعطل الجهاز. ملصق الموديل وحده لا يكفي.

## البناء على GitHub

1. أنشئ مستودعًا جديدًا وارفع **محتويات** هذا المجلد (يجب أن يكون `.github` في الجذر).
   المجلد `.github` مخفي، ورفع الملفات بالسحب في المتصفح قد يتجاوزه. الأضمن:

       git init -b main && git add . && git commit -m "WrtMax"
       git remote add origin https://github.com/USER/REPO.git && git push -u origin main

2. تبويب **Actions** ← *Build WrtMax firmware* ← **Run workflow**، اختر البروفايل وأكّد المعالج.
3. نزّل الملفات من قسم **Artifacts** بعد انتهاء البناء.

محليًا (Linux x86_64): `bash scripts/build.sh dongwon_dw02-412h-128m`

الأمر الذي ينفذه السكربت داخل مجلد ImageBuilder (وهو خاص بـ ath79/nand، فلا يحتاج TARGET/SUBTARGET):
`make image PROFILE=... PACKAGES="..." FILES=...`

استعملنا `luci-ssl-openssl` بدل `luci-ssl` لأن ImmortalWrt يعتمد OpenSSL افتراضيًا.

## شجرة المشروع

```
.github/workflows/build.yml      بناء GitHub Actions
scripts/build.sh                 تنزيل ImageBuilder والبناء
files/etc/uci-defaults/99-wrtmax-setup
files/etc/init.d/wrtmax-wifi     يكمل إعداد الواي فاي إن تأخر اكتشاف الراديو
files/usr/libexec/wrtmax-brand   هوية WrtMax على Argon
files/usr/libexec/wrtmax-wireless
files/www/luci-static/           الشعار والأيقونات و CSS
package/luci-app-quicksetup/
  Makefile                       (للبناء من المصدر)
  root/usr/share/luci/menu.d/luci-app-quicksetup.json
  root/usr/share/rpcd/acl.d/luci-app-quicksetup.json
  root/usr/libexec/rpcd/luci.quicksetup
  htdocs/luci-static/resources/view/quicksetup/index.js
branding/                        الشعار الأصلي وسكربت توليد الأيقونات
```

## بعد التثبيت

الواجهة: `http://192.168.1.20` — المستخدم `root` بدون كلمة مرور. **عيّن كلمة مرور فورًا.**
ضع جهازك على عنوان ثابت مثل `192.168.1.10/24` لأن DHCP معطّل.

## سلوكيات يجب أن تعرفها

- **SSH (dropbear) معطّل** لأنك طلبت المنفذ 80 فقط. للإنقاذ استعمل وضع failsafe،
  أو فعّله من System → Startup ثم أضف قاعدة للمنفذ 22.
- **الشبكات مفتوحة بلا كلمة مرور** كما طلبت: أي شخص قريب يستطيع الاتصال وفتح الواجهة.
- **dnsmasq و odhcpd معطّلان.** لا توجد بوابة أو DNS للراوتر نفسه؛ أضفهما من
  Network → Interfaces → lan إن احتجت إنترنت (NTP, apk/opkg).
- **HTTPS معطّل.** لتفعيله: Services → uHTTPd → HTTPS listeners ← `0.0.0.0:443`.
- **watchcat بلا قواعد**، لأن قاعدته الافتراضية تعيد التشغيل كل 6 ساعات عند انقطاع الإنترنت.
- **السويتش** يعمل بدون تقسيم VLAN (`enable_vlan=0`) ليمرّر الإطارات الموسومة إلى `br-lan.<VID>`.
- **بعد Add VLAN** ينتقل الواي فاي إلى VLAN بلا عنوان IP، فلن تصل إلى الراوتر عبر الواي فاي.
  أدره من منفذ السلك. و`Save & Apply` العادي يسترجع الإعدادات السابقة خلال 90 ثانية
  إن لم يتأكد المتصفح من الاتصال؛ استعمل `Apply unchecked` إن كنت متصلًا عبر الواي فاي.
- **قدرة الإرسال** متروكة على الافتراضي، وهو الحد الأقصى المسموح لرمز الدولة CA.
- **وضع Client** يتصل بشبكة مفتوحة فقط (لا يوجد حقل كلمة مرور في الصفحة المطلوبة).

## حالة الاختبار

فُحصت صياغة السكربتات وجُرّبت محليًا بأوامر uci وهمية. **لم تُبنَ الصورة ولم تُختبر على جهاز.**
