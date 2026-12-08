#!/usr/bin/env python3
"""Proofread and repair garbled characters, rare missing glyphs, and truncated sections
in bencao_data.json using the reference UTF-16 text file and classical TCM texts.
"""

from __future__ import annotations

import json
import re
import shutil
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
WORKSPACE_ROOT = ROOT.parents[1]
JSON_PATH = ROOT / "assets" / "data" / "bencao_data.json"
TXT_PATH = WORKSPACE_ROOT / "历代本草药性汇解（马子密 傅延龄）.txt"
EXPORT_JSON_PATH = WORKSPACE_ROOT / "v1.2.0" / "本草药性汇解-源码与数据" / "历代本草药性汇解_清洗数据.json"
REPORT_PATH = WORKSPACE_ROOT / "v1.2.0" / "乱码与生僻字校对修复清单.md"

# Whitelisted intentional spaces between CJK characters (e.g. author signatures)
SPACE_WHITELIST = {
    "北京中医药大学 颜正华",
}


def extract_shudihuang_from_txt(txt: str) -> tuple[list[dict[str, Any]], list[str]]:
    """Reconstruct complete classicalQuotes and pharmacology for 熟地黄 from TXT."""
    start = txt.find("\n熟地黄")
    if start < 0:
        raise RuntimeError("Cannot locate 熟地黄 in TXT")
    end = txt.find("\n白芍", start)
    if end < 0:
        raise RuntimeError("Cannot locate 白芍 after 熟地黄 in TXT")
    section = txt[start:end]

    hc_pos = section.find("【本草汇言】")
    ph_pos = section.find("【现代药理研究】")
    if hc_pos < 0 or ph_pos < 0:
        raise RuntimeError("Missing section headers in 熟地黄 TXT")

    hc_raw = section[hc_pos + len("【本草汇言】") : ph_pos].strip()
    ph_raw = section[ph_pos + len("【现代药理研究】") :].strip()

    # Merge wrapped lines cleanly: lines ending without full sentence punctuation or followed
    # by continuation join directly; lines starting with 《...》 or 按： start a new block.
    hc_lines = [ln.strip() for ln in hc_raw.splitlines() if ln.strip()]
    merged_hc: list[str] = []
    for ln in hc_lines:
        if (
            ln.startswith("《")
            or ln.startswith("按：")
            or ln.startswith("或问")
            or ln.startswith("或疑")
            or ln.startswith("简误：")
            or ln.startswith("地干黄")
            or ln.startswith("熟地黄（")
            or not merged_hc
        ):
            merged_hc.append(ln)
        else:
            prev = merged_hc[-1]
            # Handle inline 《医学衷中参西录》 on same line if any
            merged_hc[-1] = prev + ln

    # Split any inline "《医学衷中参西录》：" preceded by "何也异？"
    expanded_hc: list[str] = []
    for line in merged_hc:
        if "《医学衷中参西录》：" in line and not line.startswith("《医学衷中参西录》"):
            a, b = line.split("《医学衷中参西录》：", 1)
            if a.strip():
                expanded_hc.append(a.strip())
            expanded_hc.append("《医学衷中参西录》：" + b.strip())
        else:
            expanded_hc.append(line)

    quotes: list[dict[str, Any]] = []
    book_re = re.compile(r"^(《[^》]+》)[：:]\s*(.*)$")
    for line in expanded_hc:
        m = book_re.match(line)
        if m:
            book = m.group(1)
            body = m.group(2).strip()
            quotes.append({"book": book, "paragraphs": [body] if body else []})
        else:
            if not quotes:
                quotes.append({"book": "《本草汇言》", "paragraphs": [line]})
            else:
                quotes[-1]["paragraphs"].append(line)

    # Parse pharmacology numbered items
    ph_lines = [ln.strip() for ln in ph_raw.splitlines() if ln.strip()]
    merged_ph: list[str] = []
    for ln in ph_lines:
        if re.match(r"^\d+[\.．、]", ln):
            merged_ph.append(re.sub(r"^\d+[\.．、]\s*", "", ln))
        elif merged_ph:
            merged_ph[-1] += ln
        else:
            merged_ph.append(ln)

    return quotes, merged_ph


# Ordered replacement rules: (category, old, new, note)
EXACT_RULES: list[tuple[str, str, str, str]] = [
    # 1. Garbled circled numbers / control chars in pharmacology (from DOCX Symbol/Wingdings encoding)
    ("序号乱码修复", "\x81", "①", "DOCX 序号 ① 乱码（对照 TXT 恢复）"),
    ("序号乱码修复", "‚", "②", "DOCX 序号 ② 乱码（对照 TXT 恢复）"),
    ("序号乱码修复", "ƒ", "③", "DOCX 序号 ③ 乱码（对照 TXT 恢复）"),

    # 2. Wrong character / dropped normal character in DOCX vs TXT
    ("错别字与漏字校对", "硵砂", "硇砂", "《药类法象》原文作「硇砂」（对照 TXT 与古籍校对）"),
    ("错别字与漏字校对", "不能其源", "不能浥其源", "《本经疏证》瓜蒌：「是为能益液而不能浥其源」（对照 TXT 补「浥」字）"),
    ("错别字与漏字校对", "湿热郁 之气", "湿热郁浥之气", "《本草纲目》绿豆芽：「但受湿热郁浥之气，故颇发疮动气」"),
    ("错别字与漏字校对", "不取 肾之物", "不取浥肾之物", "《本经疏证》瓜蒌/天花粉：「何不取浥肾之物，真浚其源」"),
    ("错别字与漏字校对", "远 有形之肾阴救之", "远挹有形之肾阴救之", "《本经疏证》瓜蒌/天花粉：「远挹有形之肾阴救之」"),
    ("错别字与漏字校对", "肌动蛋 白-三磷酸腺苷", "肌动蛋白-三磷酸腺苷", "芦根现代药理多余断行空格清理"),
    ("错别字与漏字校对", "小半夏汤 散其火", "小半夏汤劫散其火", "《本经疏证》半夏：「故小半夏汤劫散其火，胃中自安」"),
    ("错别字与漏字校对", "亦 颓疝", "亦祛颓疝", "《景岳全书·本草正》山楂：「去积块，亦祛颓疝」"),
    ("错别字与漏字校对", "恶 草，忌芦笋", "恶蘘草，忌芦笋", "《本草蒙筌》巴豆：「反牵牛，恶蘘草，忌芦笋酱豉冷水」"),
    ("错别字与漏字校对", "用赤小豆，□草为末", "用赤小豆，葍草为末", "《药性论》白蔹：「用赤小豆，葍草为末，鸡子白调」"),
    ("错别字与漏字校对", "偏行疏 泄", "偏行疏泄", "《本草乘雅半偈》白芍多余空格清理"),
    ("错别字与漏字校对", "辛 之患消渴九年", "辛祐之患消渴九年", "《本草思辨录》白芍：「辛祐之患消渴九年」"),
    ("错别字与漏字校对", "宋元陈承谓", "宋元祐陈承谓", "《本草崇原》细辛：「宋元祐陈承谓」（补「祐」字）"),
    ("错别字与漏字校对", "气化 密", "气化脓密", "《雷公炮制药性解》鹿茸：「旧者未去，新者随之，气化脓密」"),
    ("错别字与漏字校对", "鼻塞目黄耳聋面 ", "鼻塞目黄耳聋面疱", "《名医别录》山茱萸：「鼻塞目黄耳聋面疱」"),
    ("错别字与漏字校对", "中风挛 ，中恶昏乱", "中风挛蜷，中恶昏乱", "《本草蒙筌》当归：「中风挛蜷，中恶昏乱」"),
    ("错别字与漏字校对", "与藉幽深者不相侔", "与缊藉幽深者不相侔", "《本草乘雅半偈》款冬花：「与缊藉幽深者不相侔也」"),
    ("错别字与漏字校对", "其坚转引而行之", "其瘛坚转引而行之", "《灵枢·周痹》/磁石：「其瘛坚，转引而行之」"),
    ("错别字与漏字校对", "捣取自然汁，滴耳；", "捣取自然汁，滴聤耳；", "《得配本草》薄荷：「捣取自然汁，滴聤耳」"),

    # 3. Rare CJK glyphs restored (from TXT U+E300 / DOCX blank gaps)
    ("生僻字还原", "大黄 虫丸", "大黄蟅虫丸", "《金匮要略》方名，统一还原为「大黄蟅虫丸」（与本书其余 48 处用字一致）"),
    ("生僻字还原", "桃仁、 虫逐瘀", "桃仁、蟅虫逐瘀", "桃仁、蟅虫配伍还原「蟅」字"),
    ("生僻字还原", "与虫辈比烈", "与蟅虫辈比烈", "《本经疏证》桃仁：「虽桃仁亦只与蟅虫辈比烈矣」（DOCX 漏「蟅」字）"),
    ("生僻字还原", "桃仁干漆虫辈为坐药", "桃仁干漆蟅虫辈为坐药", "《本经疏证》桃仁：「纵以桃仁干漆蟅虫辈为坐药」（DOCX 漏「蟅」字）"),
    ("生僻字还原", "紫葳牡丹桃仁虫通血", "紫葳牡丹桃仁蟅虫通血", "《本经疏证》阿胶：「用紫葳牡丹桃仁蟅虫通血」（DOCX 漏「蟅」字）"),
    ("生僻字还原", "观寇宗《衍义》", "观寇宗奭《衍义》", "北宋本草学家寇宗奭（DOCX 漏「奭」字）"),
    ("生僻字还原", "寇宗 ", "寇宗奭", "北宋本草学家寇宗奭《本草衍义》"),
    ("生僻字还原", "宗 曰：驴皮煎胶", "宗奭曰：驴皮煎胶", "阿胶条寇宗奭引文补「奭」字"),
    ("生僻字还原", "身体 羸", "身体尪羸", "《金匮要略》防风/《本经》：「身体尪羸，脚肿如脱」"),
    ("生僻字还原", "传变之为损， 瘠之为羸", "传变之为损，尪瘠之为羸", "《本经疏证》：「尪瘠之为羸」"),
    ("生僻字还原", "筋惕肉 ，", "筋惕肉瞤，", "《伤寒论》：「厥逆，筋惕肉瞤」"),
    ("生僻字还原", "畏厥逆筋惕肉耶", "畏厥逆筋惕肉瞤耶", "附子条：「独不畏厥逆筋惕肉瞤耶」（DOCX 漏「瞤」字）"),
    ("生僻字还原", "畏厥逆筋惕肉 耶", "畏厥逆筋惕肉瞤耶", "附子条：「独不畏厥逆筋惕肉瞤耶」"),
    ("生僻字还原", "头眩身 ，", "头眩身瞤，", "干姜条：「曰头眩身瞤」"),
    ("生僻字还原", "头眩身 动", "头眩身瞤动", "《伤寒论》真武汤证：「头眩身瞤动，振振欲擗地」"),
    ("生僻字还原", "口眼 斜", "口眼喎斜", "天南星条：「为口眼喎斜」"),
    ("生僻字还原", "治口 舌糜", "治口喎舌糜", "《本草纲目》天南星：「而治口喎舌糜」"),
    ("生僻字还原", "涂 舌糜", "涂喎舌糜", "《本草备要》天南星：「配石菖蒲，涂喎舌糜」"),
    ("生僻字还原", "治中风口；配藿香", "治中风口喎；配藿香", "白附子条：「治中风口喎」（DOCX 漏「喎」字）"),
    ("生僻字还原", "为治中 而不加参", "为治中暍而不加参", "《本草思辨录》人参：「许叔微以白虎汤为治中暍而不加参」"),
    ("生僻字还原", "主寒热 疟", "主寒热痎疟", "《本经逢原》何首乌：「主寒热痎疟」"),
    ("生僻字还原", "故治 疟。", "故治痎疟。", "《本草崇原》龟甲：「故治痎疟」"),
    ("生僻字还原", "食酸齿楚 ", "食酸齿楚齼", "《本草备要》胡桃肉补「齼」字"),
    ("生僻字还原", "四乌 骨", "四乌鲗骨", "《黄帝内经·素问》：「四乌鲗骨一藘茹」（与 TXT 统一作「鲗」）"),

    # 面皯 (U+76AF, 音干，去声，面黑气)
    ("生僻字还原", "面 疵瘢", "面皯疵瘢", "白芷条：「面皯疵瘢」"),
    ("生僻字还原", "去面 疵瘢", "去面皯疵瘢", "白芷条：「去面皯疵瘢」"),
    ("生僻字还原", "目痒泪出，面 ，去声", "目痒泪出，面皯，去声", "白芷条：「面皯，去声，面黑气」"),
    ("生僻字还原", "风头脑痛，面 。", "风头脑痛，面皯。", "《神农本草经》辛夷：「风头脑痛，面皯」"),
    ("生僻字还原", "风头脑痛，面 ，解肌", "风头脑痛，面皯，解肌", "辛夷条：「面皯」"),
    ("生僻字还原", "则为头痛，面 ，鼻塞", "则为头痛，面皯，鼻塞", "辛夷条：「面皯」"),
    ("生僻字还原", "及头痛面 ，黑斑", "及头痛面皯，黑斑", "辛夷条：「头痛面皯」"),
    ("生僻字还原", "故治面 ， ，黑色也", "故治面皯，皯，黑色也", "《本草崇原》辛夷：「故治面皯，皯，黑色也」"),
    ("生僻字还原", "并头痛面 ，目眩", "并头痛面皯，目眩", "辛夷条：「头痛面皯」"),
    ("生僻字还原", "升散风邪。面 。去皮毛", "升散风邪。面皯。去皮毛", "辛夷条：「面皯」"),
    ("生僻字还原", "治粉滓面 ，用山慈姑", "治粉滓面皯，用山慈姑", "《普济方》山慈姑：「治粉滓面皯」"),
    ("生僻字还原", "去齄疱 黯", "去齄疱皯黯", "白果条：「去齄疱皯黯」"),
    ("生僻字还原", "洗 黯，入面脂", "洗皯黯，入面脂", "白附子条：「洗皯黯」"),
    ("生僻字还原", "面 瘢疵", "面皯瘢疵", "白附子条：「面皯瘢疵」"),
    ("生僻字还原", "去面 黑，润肌肤", "去面皯黑，润肌肤", "冬瓜皮条：「去面皯黑」"),
    ("生僻字还原", "治面上 疱，令人", "治面上皯疱，令人", "白及条：「治面上皯疱」"),
    ("生僻字还原", "治面上 。", "治面上皯。", "白及条：「治面上皯」"),
    ("生僻字还原", "除面上 疱， 音干", "除面上皯疱，皯音干", "《本草备要》白及：「除面上皯疱，皯音干，去声，面黑气」"),
    ("生僻字还原", "能灭黑 ，及诸疮", "能灭黑皯，及诸疮", "僵蚕条：「灭黑皯」"),
    ("生僻字还原", "消黑 ，男子阴疡", "消黑皯，男子阴疡", "僵蚕条：「消黑皯」"),
    ("生僻字还原", "灭黑 令人面色好", "灭黑皯令人面色好", "僵蚕条：「灭黑皯」"),
    ("生僻字还原", "故能去面 ，及目中浮翳", "故能去面皯，及目中浮翳", "麝香条：「去面皯」"),
    ("生僻字还原", "久服去面黑 ，好颜色", "久服去面黑皯，好颜色", "《神农本草经》玉竹：「去面黑皯」"),
    ("生僻字还原", "去面上之黑 ，好颜色", "去面上之黑皯，好颜色", "玉竹条：「去面上之黑皯」"),
    ("生僻字还原", "去面上之 ，好颜色", "去面上之皯，好颜色", "《神农本草经读》玉竹：「去面上之皯」"),
    ("生僻字还原", "面生 疱", "面生皯疱", "辛夷/玉竹条：「面生皯疱」"),
    ("生僻字还原", "汁：去面 。", "汁：去面皯。", "《神农本草经》菟丝子：「汁：去面皯」"),
    ("生僻字还原", "汁去面 。亦滑泽", "汁去面皯。亦滑泽", "菟丝子条：「汁去面皯」"),
    ("生僻字还原", "如菟丝子之去面 ，亦其", "如菟丝子之去面皯，亦其", "菟丝子条：「去面皯」"),
    ("生僻字还原", "菟丝子汁去面 ，徐氏不解", "菟丝子汁去面皯，徐氏不解", "菟丝子条：「去面皯」"),

    # 4. Punctuation / missing separator fixes
    ("标点与断句规范", "兼擅二者之长 故太阳", "兼擅二者之长，故太阳", "葛根条补全逗号分隔"),
    ("标点与断句规范", "坚筋骨 治表", "坚筋骨，治表", "地骨皮条补全逗号分隔"),
    ("标点与断句规范", "汤蜘蛛散竹皮大丸枳实薤白桂枝汤四逆散防己黄芪汤桂苓五味甘草去桂加干姜细辛汤", "汤、蜘蛛散、竹皮大丸、枳实薤白桂枝汤、四逆散、防己黄芪汤、桂苓五味甘草去桂加干姜细辛汤", "麻黄条经方名间原 TXT 隔号处补顿号分隔"),
    ("标点与断句规范", "阳也，无毒?入足阳明", "阳也，无毒。入足阳明", "升麻《本草新编》非疑问半角问号改为句号"),
    ("标点与断句规范", "夜多小便?干者治嗽", "夜多小便。干者治嗽", "干姜《药性论》非疑问半角问号改为句号"),
    ("标点与断句规范", "秦艽为使?主霍乱不止", "秦艽为使。主霍乱不止", "干姜《药性论》非疑问半角问号改为句号"),
]


def apply_proofreading() -> None:
    data = json.loads(JSON_PATH.read_text(encoding="utf-8"))
    txt = TXT_PATH.read_bytes().decode("utf-16")

    changes: list[tuple[str, str, str, str, str]] = []  # (cat, herb, old, new, note)

    # First: fix 熟地黄 truncation from TXT
    shudihuang = next(h for h in data["herbs"] if h["name"] == "熟地黄")
    old_q_count = len(shudihuang["classicalQuotes"])
    old_p_count = len(shudihuang["pharmacology"])
    new_quotes, new_pharma = extract_shudihuang_from_txt(txt)
    shudihuang["classicalQuotes"] = new_quotes
    shudihuang["pharmacology"] = new_pharma
    changes.append((
        "严重截断恢复",
        "熟地黄",
        f"原 JSON 仅 {old_q_count} 部典籍（《本草衍义补遗》在「一名」后截断并混入药理残段）、0 条现代药理",
        f"依据 TXT 完整恢复全部 {len(new_quotes)} 部典籍引用与 {len(new_pharma)} 条现代药理研究",
        "DOCX 在「一名苄，一名芑」处异常截断约 9000 字，已对照 TXT 全量恢复",
    ))

    # Helper to transform strings inside each herb
    def fix_string(herb_name: str, s: str) -> str:
        out = s
        for cat, old, new, note in EXACT_RULES:
            if old in out:
                cnt = out.count(old)
                out = out.replace(old, new)
                changes.append((cat, herb_name, old, new, f"{note}（{cnt} 处）" if cnt > 1 else note))

        # Convert remaining ASCII '?' after CJK/punctuation into full-width '？'
        if "?" in out:
            new_out = re.sub(r"(?<=[\u4e00-\u9fff\u3000-\u303f\uff00-\uffef])\?", "？", out)
            if new_out != out:
                cnt = out.count("?") - new_out.count("?")
                changes.append((
                    "标点与断句规范",
                    herb_name,
                    "中文句末半角 ?",
                    "全角 ？",
                    f"将 {cnt} 处中文疑问句末半角 ? 规范为全角 ？",
                ))
                out = new_out
        return out

    # Walk all herbs and frontMatter/categories/classicalBooks
    for fm in data.get("frontMatter", []):
        if "paragraphs" in fm:
            fm["paragraphs"] = [fix_string(fm.get("title", "卷首"), p) for p in fm["paragraphs"]]

    for h in data["herbs"]:
        hname = h["name"]
        for field in ("rawOverview", "originSource", "medicinalPart", "producingAreas", "growthHabits", "natureFlavor", "meridiansRaw", "efficacy", "clinicalNames"):
            if isinstance(h.get(field), str) and h[field]:
                h[field] = fix_string(hname, h[field])
        for q in h.get("classicalQuotes", []):
            q["paragraphs"] = [fix_string(hname, p) for p in q.get("paragraphs", [])]
        h["pharmacology"] = [fix_string(hname, p) for p in h.get("pharmacology", [])]

    # Validation checks
    raw_out = json.dumps(data, ensure_ascii=False)
    for bad in ("\x81", "‚", "ƒ", "\ue300", "\ufffd"):
        assert bad not in raw_out, f"Unexpected garble character still present: {bad!r}"

    # Verify no unexpected CJK-space-CJK remains
    leftover_gaps = []
    for h in data["herbs"]:
        for q in h["classicalQuotes"]:
            for p in q["paragraphs"]:
                for m in re.finditer(r"[\u4e00-\u9fff][ \t]+[\u4e00-\u9fff，。、；：！？]", p):
                    ctx = p[max(0, m.start() - 10) : min(len(p), m.end() + 10)]
                    if not any(w in ctx for w in SPACE_WHITELIST):
                        leftover_gaps.append((h["name"], ctx))
    for fm in data.get("frontMatter", []):
        for p in fm.get("paragraphs", []):
            for m in re.finditer(r"[\u4e00-\u9fff][ \t]+[\u4e00-\u9fff，。、；：！？]", p):
                ctx = p[max(0, m.start() - 10) : min(len(p), m.end() + 10)]
                if not any(w in ctx for w in SPACE_WHITELIST):
                    leftover_gaps.append((fm.get("title", "frontMatter"), ctx))

    print("Meta:", data["meta"])
    print("Total herbs:", len(data["herbs"]))
    print("Total change entries:", len(changes))
    print("Remaining CJK-space-CJK gaps:", len(leftover_gaps), leftover_gaps[:10])
    print("Remaining ASCII '?' count:", raw_out.count("?"))
    print("Remaining '□' count:", raw_out.count("□"))

    JSON_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    EXPORT_JSON_PATH.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(JSON_PATH, EXPORT_JSON_PATH)

    # Write detailed Markdown report
    by_cat: dict[str, list[tuple[str, str, str, str]]] = {}
    for cat, herb, old, new, note in changes:
        by_cat.setdefault(cat, []).append((herb, old, new, note))

    lines = [
        "# 《历代本草药性汇解》v1.2.0 乱码与生僻字校对修复清单",
        "",
        f"- 校对基准：`历代本草药性汇解（马子密 傅延龄）.txt`（UTF-16LE）与中医本草古籍原典",
        f"- 数据统计：{data['meta']['totalHerbs']} 味中药 · {data['meta']['totalCategories']} 大功效分类 · {data['meta']['totalCoreClassicalBooks']} 部核心古籍",
        f"- 累计修复项：{len(changes)} 处（另保留麻黄《本草新编》原书即缺文的 `邪亦□□□□不死者幸也` 1 处共 4 个 `□`，不作臆改）",
        "",
    ]
    for cat, items in by_cat.items():
        lines.append(f"## {cat}（{len(items)} 处）")
        lines.append("")
        lines.append("| 药材 / 栏目 | 原文片段 / 问题 | 修复后内容 | 校对依据 |")
        lines.append("| --- | --- | --- | --- |")
        for herb, old, new, note in items:
            o = old.replace("|", "\\|").replace("\n", " ")
            n = new.replace("|", "\\|").replace("\n", " ")
            nt = note.replace("|", "\\|").replace("\n", " ")
            lines.append(f"| {herb} | `{o}` | `{n}` | {nt} |")
        lines.append("")

    REPORT_PATH.write_text("\n".join(lines), encoding="utf-8")
    print(f"Wrote cleaned JSON to {JSON_PATH}")
    print(f"Wrote report to {REPORT_PATH}")


if __name__ == "__main__":
    apply_proofreading()
