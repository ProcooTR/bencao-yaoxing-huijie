#!/usr/bin/env python3
"""
Parse and clean 历代本草药性汇解.docx into structured JSON for offline Flutter app.
"""

import html
import json
import os
import re
import xml.etree.ElementTree as ET
import zipfile
from collections import Counter, defaultdict

from pypinyin import Style, lazy_pinyin

DOCX_PATH = "/home/antigravity/历代本草药性汇解.docx"
OUT_APP_JSON = "/home/antigravity/bencao_app/assets/data/bencao_data.json"
OUT_ROOT_JSON = "/home/antigravity/历代本草药性汇解_清洗数据.json"

CORE_BOOKS_CHRONOLOGICAL = [
    "《神农本草经》",
    "《名医别录》",
    "《药性论》",
    "《本草拾遗》",
    "《海药本草》",
    "《日华子本草》",
    "《开宝本草》",
    "《本草图经》",
    "《本草衍义》",
    "《药类法象》",
    "《珍珠囊》",
    "《药性赋》",
    "《汤液本草》",
    "《本草衍义补遗》",
    "《本草发挥》",
    "《本草纲目》",
    "《本草经疏》",
    "《本草蒙筌》",
    "《本草乘雅》",
    "《药性解》",
    "《药鉴》",
    "《景岳全书》",
    "《本草备要》",
    "《本经逢原》",
    "《本草崇原》",
    "《本草新编》",
    "《本草经解》",
    "《神农本草经百种录》",
    "《本草纲目拾遗》",
    "《本草求真》",
    "《得配本草》",
    "《神农本草经读》",
    "《本经疏证》",
    "《本草分经》",
    "《本草思辨录》",
    "《医学衷中参西录》",
]

HERB_PINYIN_OVERRIDES = {
    "薄荷": (["bo", "he"], []),
    "射干": (["she", "gan"], []),
    "蔓荆子": (["man", "jing", "zi"], []),
    "白术": (["bai", "zhu"], []),
    "苍术": (["cang", "zhu"], []),
    "莪术": (["e", "zhu"], []),
    "厚朴": (["hou", "po"], []),
    "桔梗": (["jie", "geng"], []),
    "阿胶": (["e", "jiao"], ["a jiao", "aj"]),
    "黄柏": (["huang", "bai"], ["huang bo", "hb"]),
    "侧柏叶": (["ce", "bai", "ye"], []),
    "柏子仁": (["bai", "zi", "ren"], []),
    "车前子": (["che", "qian", "zi"], []),
    "大黄": (["da", "huang"], ["dai huang", "dh"]),
    "没药": (["mo", "yao"], []),
    "茜草": (["qian", "cao"], []),
    "王不留行": (["wang", "bu", "liu", "xing"], []),
    "炮姜": (["pao", "jiang"], []),
    "降香": (["jiang", "xiang"], []),
    "沉香": (["chen", "xiang"], []),
    "海蛤壳": (["hai", "ge", "ke"], []),
    "蛤蚧": (["ge", "jie"], []),
    "防己": (["fang", "ji"], []),
    "人参": (["ren", "shen"], []),
    "玄参": (["xuan", "shen"], []),
    "苦参": (["ku", "shen"], []),
    "丹参": (["dan", "shen"], []),
    "北沙参": (["bei", "sha", "shen"], []),
    "南沙参": (["nan", "sha", "shen"], []),
    "太子参": (["tai", "zi", "shen"], []),
    "西洋参": (["xi", "yang", "shen"], []),
    "党参": (["dang", "shen"], []),
    "血余炭": (["xue", "yu", "tan"], []),
    "血竭": (["xue", "jie"], []),
    "泽泻": (["ze", "xie"], []),
    "萆薢": (["bi", "xie"], []),
    "萹蓄": (["bian", "xu"], []),
    "石韦": (["shi", "wei"], []),
    "石斛": (["shi", "hu"], []),
    "瞿麦": (["qu", "mai"], []),
    "芫花": (["yuan", "hua"], []),
    "旋覆花": (["xuan", "fu", "hua"], []),
    "葶苈子": (["ting", "li", "zi"], []),
    "紫菀": (["zi", "wan"], []),
    "诃子": (["he", "zi"], []),
    "桑螵蛸": (["sang", "piao", "xiao"], []),
    "海螵蛸": (["hai", "piao", "xiao"], []),
    "秦艽": (["qin", "jiao"], []),
    "豨莶草": (["xi", "xian", "cao"], []),
    "山楂": (["shan", "zha"], []),
    "神曲": (["shen", "qu"], []),
    "莱菔子": (["lai", "fu", "zi"], []),
    "牡蛎": (["mu", "li"], []),
    "代赭石": (["dai", "zhe", "shi"], []),
    "刺蒺藜": (["ci", "ji", "li"], []),
    "麝香": (["she", "xiang"], []),
    "山茱萸": (["shan", "zhu", "yu"], []),
    "巴戟天": (["ba", "ji", "tian"], []),
    "肉苁蓉": (["rou", "cong", "rong"], []),
    "菟丝子": (["tu", "si", "zi"], []),
    "黄芪": (["huang", "qi"], []),
    "白芍": (["bai", "shao"], []),
    "赤芍": (["chi", "shao"], []),
    "白蔹": (["bai", "lian"], []),
    "藁本": (["gao", "ben"], []),
    "香薷": (["xiang", "ru"], []),
    "连翘": (["lian", "qiao"], []),
    "木贼": (["mu", "zei"], []),
    "淡豆豉": (["dan", "dou", "chi"], []),
    "牛蒡子": (["niu", "bang", "zi"], []),
    "荜茇": (["bi", "ba"], []),
    "薤白": (["xie", "bai"], []),
    "香橼": (["xiang", "yuan"], []),
    "虻虫": (["meng", "chong"], []),
    "蟅虫": (["zhe", "chong"], []),
    "槟榔": (["bing", "lang"], []),
    "白及": (["bai", "ji"], []),
    "芡实": (["qian", "shi"], []),
    "龟甲": (["gui", "jia"], []),
    "鳖甲": (["bie", "jia"], []),
    "水蛭": (["shui", "zhi"], []),
    "合欢皮": (["he", "huan", "pi"], []),
    "蝉蜕": (["chan", "tui"], []),
    "礞石": (["meng", "shi"], []),
    "川楝子": (["chuan", "lian", "zi"], []),
    "苦楝皮": (["ku", "lian", "pi"], []),
    "吴茱萸": (["wu", "zhu", "yu"], []),
    "川芎": (["chuan", "xiong"], []),
    "全蝎": (["quan", "xie"], []),
    "饴糖": (["yi", "tang"], []),
    "露蜂房": (["lu", "feng", "fang"], []),
    "槐花、槐实": (["huai", "hua", "huai", "shi"], ["hh"]),
    "佛手": (["fo", "shou"], []),
    "大腹皮": (["da", "fu", "pi"], []),
    "瓦楞子": (["wa", "leng", "zi"], []),
    "大青叶": (["da", "qing", "ye"], []),
    "青黛": (["qing", "dai"], []),
    "白芥子": (["bai", "jie", "zi"], []),
    "麻黄": (["ma", "huang"], []),
    "大戟": (["da", "ji"], []),
    "火麻仁": (["huo", "ma", "ren"], []),
    "皂荚": (["zao", "jia"], []),
    "竹沥": (["zhu", "li"], []),
    "竹茹": (["zhu", "ru"], []),
    "海藻": (["hai", "zao"], []),
    "草豆蔻": (["cao", "dou", "kou"], []),
    "白豆蔻": (["bai", "dou", "kou"], []),
    "肉豆蔻": (["rou", "dou", "kou"], []),
    "砂仁": (["sha", "ren"], []),
    "地肤子": (["di", "fu", "zi"], []),
    "泽漆": (["ze", "qi"], []),
    "茵陈": (["yin", "chen"], []),
    "薏苡仁": (["yi", "yi", "ren"], []),
    "藿香": (["huo", "xiang"], []),
    "木香": (["mu", "xiang"], []),
    "枳实": (["zhi", "shi"], []),
    "三棱": (["san", "leng"], []),
    "地榆": (["di", "yu"], []),
    "大蓟": (["da", "ji"], []),
    "小蓟": (["xiao", "ji"], []),
    "延胡索": (["yan", "hu", "suo"], []),
    "棕榈炭": (["zong", "lv", "tan"], ["zong lu tan", "zlt"]),
    "白扁豆": (["bai", "bian", "dou"], []),
    "续断": (["xu", "duan"], []),
    "紫河车": (["zi", "he", "che"], []),
    "桑椹": (["sang", "shen"], []),
    "沙苑子": (["sha", "yuan", "zi"], []),
    "淫羊藿": (["yin", "yang", "huo"], []),
    "枸杞子": (["gou", "qi", "zi"], []),
    "女贞子": (["nv", "zhen", "zi"], ["nu zhen zi"]),
    "重楼": (["chong", "lou"], []),
    "蚤休": (["zao", "xiu"], []),
    "鸦胆子": (["ya", "dan", "zi"], []),
    "黄芩": (["huang", "qin"], []),
    "虎杖": (["hu", "zhang"], []),
    "红花": (["hong", "hua"], []),
    "穿山甲": (["chuan", "shan", "jia"], []),
    "自然铜": (["zi", "ran", "tong"], []),
    "花蕊石": (["hua", "rui", "shi"], []),
    "蒲黄": (["pu", "huang"], []),
    "姜黄": (["jiang", "huang"], []),
    "藕节": (["ou", "jie"], []),
    "苏木": (["su", "mu"], []),
    "郁金": (["yu", "jin"], []),
    "鸡血藤": (["ji", "xue", "teng"], []),
    "贯众": (["guan", "zhong"], []),
    "琥珀": (["hu", "po"], []),
    "磁石": (["ci", "shi"], []),
    "石菖蒲": (["shi", "chang", "pu"], []),
    "仙茅": (["xian", "mao"], []),
    "何首乌": (["he", "shou", "wu"], []),
    "明矾": (["ming", "fan"], []),
    "瓜蒂": (["gua", "di"], []),
    "蛇床子": (["she", "chuang", "zi"], []),
    "硫磺": (["liu", "huang"], []),
    "雄黄": (["xiong", "huang"], []),
    "五倍子": (["wu", "bei", "zi"], []),
    "赤石脂": (["chi", "shi", "zhi"], []),
    "浮小麦": (["fu", "xiao", "mai"], []),
    "椿皮": (["chun", "pi"], []),
    "乌梅": (["wu", "mei"], []),
    "乌药": (["wu", "yao"], []),
    "乌梢蛇": (["wu", "shao", "she"], []),
    "白头翁": (["bai", "tou", "weng"], []),
    "白薇": (["bai", "wei"], []),
    "败酱草": (["bai", "jiang", "cao"], []),
    "夏枯草": (["xia", "ku", "cao"], []),
    "知母": (["zhi", "mu"], []),
    "胡黄连": (["hu", "huang", "lian"], []),
    "栀子": (["zhi", "zi"], []),
    "决明子": (["jue", "ming", "zi"], []),
    "漏芦": (["lou", "lu"], []),
    "天竺黄": (["tian", "zhu", "huang"], []),
    "川贝母": (["chuan", "bei", "mu"], []),
    "浙贝母": (["zhe", "bei", "mu"], []),
    "海浮石": (["hai", "fu", "shi"], []),
    "百部": (["bai", "bu"], []),
    "前胡": (["qian", "hu"], []),
    "威灵仙": (["wei", "ling", "xian"], []),
    "海桐皮": (["hai", "tong", "pi"], []),
    "蚕砂": (["can", "sha"], []),
    "丝瓜络": (["si", "gua", "luo"], []),
    "冬葵子": (["dong", "kui", "zi"], []),
    "海金沙": (["hai", "jin", "sha"], []),
    "金钱草": (["jin", "qian", "cao"], []),
    "灯心草": (["deng", "xin", "cao"], []),
    "通草": (["tong", "cao"], []),
    "滑石": (["hua", "shi"], []),
    "猪苓": (["zhu", "ling"], []),
    "茯苓": (["fu", "ling"], []),
    "佩兰": (["pei", "lan"], []),
    "青木香": (["qing", "mu", "xiang"], []),
    "九香虫": (["jiu", "xiang", "chong"], []),
    "荔枝核": (["li", "zhi", "he"], []),
    "柿蒂": (["shi", "di"], []),
    "檀香": (["tan", "xiang"], []),
    "高良姜": (["gao", "liang", "jiang"], []),
    "小茴香": (["xiao", "hui", "xiang"], []),
    "花椒": (["hua", "jiao"], []),
    "干姜": (["gan", "jiang"], []),
    "附子": (["fu", "zi"], []),
    "乌头": (["wu", "tou"], []),
    "肉桂": (["rou", "gui"], []),
    "丁香": (["ding", "xiang"], []),
}

SUB_MAP = str.maketrans("0123456789+-", "₀₁₂₃₄₅₆₇₈₉₊₋")
SUP_MAP = str.maketrans("0123456789+-", "⁰¹²³⁴⁵⁶⁷⁸⁹⁺⁻")

STANDARD_FLAVORS = ["辛", "甘", "苦", "酸", "咸", "淡", "涩"]
STANDARD_MERIDIANS = [
    "肺", "大肠", "胃", "脾", "心", "小肠", "膀胱", "肾", "心包", "三焦", "胆", "肝"
]


def clean_text(raw: str) -> str:
    text = html.unescape(raw)
    text = re.sub(
        r"<sub>(.*?)</sub>",
        lambda m: m.group(1).translate(SUB_MAP),
        text,
        flags=re.IGNORECASE,
    )
    text = re.sub(
        r"<sup>(.*?)</sup>",
        lambda m: m.group(1).translate(SUP_MAP),
        text,
        flags=re.IGNORECASE,
    )
    text = re.sub(r"</?(?:OL|UL)(?:\s+[^>]*)?>", "", text, flags=re.IGNORECASE)
    text = text.replace("\u3000", " ").strip()
    return text


def compute_pinyin_info(name: str):
    if name in HERB_PINYIN_OVERRIDES:
        syllables, extra_aliases = HERB_PINYIN_OVERRIDES[name]
    else:
        clean_name = re.sub(r"[、·（）\(\)]", "", name)
        syllables = lazy_pinyin(clean_name, style=Style.NORMAL, errors="ignore")
        extra_aliases = []

    syllables = [s.lower().replace("ü", "v") for s in syllables if s]
    full_spaced = " ".join(syllables)
    full_joined = "".join(syllables)
    initials = "".join(s[0] for s in syllables if s)
    first_letter = initials[0].upper() if initials else "#"

    aliases = list(extra_aliases)
    if "lv" in full_joined:
        aliases.append(full_joined.replace("lv", "lu"))
    if "nv" in full_joined:
        aliases.append(full_joined.replace("nv", "nu"))

    return {
        "pinyin": full_spaced,
        "pinyinFull": full_joined,
        "pinyinInitials": initials,
        "firstLetter": first_letter,
        "pinyinAliases": aliases,
    }


def extract_natures_and_flavors(nf_text: str):
    natures = []
    temp = nf_text
    for nat in ["大寒", "微寒", "微温", "大热", "微凉"]:
        if nat in temp:
            natures.append(nat)
            temp = temp.replace(nat, " ")
    for nat in ["寒", "温", "热", "凉", "平"]:
        if nat in temp:
            natures.append(nat)

    flavors = [flv for flv in STANDARD_FLAVORS if flv in nf_text]
    return natures, flavors


def extract_meridians(mer_text: str):
    return [m for m in STANDARD_MERIDIANS if m in mer_text]


def split_first_sentence_origin(sent: str):
    """
    Split a sentence like '大戟为大戟科植物...的干燥根，均系野生，前者又称...'
    into (origin_source, medicinal_part, trailing_clauses).
    """
    # Check if there's an inline ", 主产..." / ", 均系野生..." / ", 生于..." / ", 栽培..."
    m_trail = re.search(r"[，,]\s*((?:主产|均系野生|野生|栽培|生于|全国|各地|产于|多系|现亦有).*)$", sent)
    core = sent[: m_trail.start()].strip() if m_trail else sent
    trailing = m_trail.group(1).strip() if m_trail else ""

    origin_source = ""
    medicinal_part = ""
    m_orig = re.match(r"^(.+?)(?:为|系|乃|是)(.+)$", core)
    if m_orig:
        body = m_orig.group(2).strip()
    else:
        body = core

    part_match = re.match(
        r"^(.+?(?:植物|动物|昆虫|真菌|矿物|矿石|族|鸟纲|爬行纲)[^的]*?)(?:的)(.+)$",
        body,
    )
    if part_match:
        origin_source = part_match.group(1).strip()
        medicinal_part = part_match.group(2).strip()
    else:
        idx = body.rfind("的")
        if idx != -1 and 1 < len(body) - idx - 1 <= 26:
            origin_source = body[:idx].strip()
            medicinal_part = body[idx + 1 :].strip()
        else:
            origin_source = body

    return origin_source, medicinal_part, trailing


def parse_overview(herb_name: str, overview: str):
    # Pre-fix obvious typo like "归心。肝经。" -> "归心、肝经。" without touching "归...经。功效..."
    norm_overview = re.sub(
        r"(归[^，。；\n]{1,4})。([心肝脾肺肾胃胆大小肠膀胱三焦包]{1,4}经)",
        r"\1、\2",
        overview,
    )
    sents = [s.rstrip("。").strip() for s in re.split(r"(?<=。)", norm_overview) if s.strip()]

    origin_sources = []
    medicinal_parts = []
    producing_areas = []
    growth_habits = []
    nature_flavors = []
    meridians_list = []
    efficacies = []
    clinical_list = []

    origin_type = "植物"
    head_txt = overview[:90]
    if any(k in head_txt for k in ["科动物", "科昆虫", "哺乳动物", "脊椎动物", "动物"]) or any(
        k in herb_name for k in ["蛇", "蝎", "虫", "蛤", "龟", "鳖", "鹿", "羚羊", "麝香", "牛黄", "熊胆", "蝉蜕", "僵蚕", "蜈蚣", "水蛭", "穿山甲", "蜂蜜", "鸡内金", "紫河车", "露蜂房", "牡蛎", "珍珠", "石决明", "瓦楞子", "海蛤壳", "蚕砂", "五灵脂", "阿胶", "血余炭", "刺猬皮", "水牛角", "桑螵蛸", "海螵蛸", "地龙"]
    ):
        origin_type = "动物"
    elif any(k in head_txt for k in ["矿物", "矿石", "盐类", "碳酸盐", "氧化物", "硫化物", "硅酸盐", "硫酸盐", "磷酸盐"]) or herb_name in ["石膏", "滑石", "芒硝", "自然铜", "花蕊石", "朱砂", "磁石", "代赭石", "海浮石", "礞石", "明矾", "炉甘石", "硫磺", "雄黄", "赤石脂", "灶心土", "琥珀"]:
        origin_type = "矿物"
    elif any(k in head_txt for k in ["科真菌", "菌核", "麦角菌", "真菌", "寄生菌"]):
        origin_type = "真菌"

    # Special processing/fermentation items like 淡豆豉, 神曲, 饴糖, 冰片, 血余炭
    if herb_name in ["竹沥", "天竺黄"]:
        origin_type = "植物"

    seen_nf = False
    seen_mer = False
    seen_eff = False

    def route_trailing(trailing: str):
        if not trailing:
            return
        if "生于" in trailing and "主产" in trailing:
            m = re.search(r"[，,;；]\s*(生于.*)$", trailing)
            if m:
                producing_areas.append(trailing[: m.start()].strip("，,;； "))
                growth_habits.append(m.group(1).strip())
                return
        if trailing.startswith("生于") or trailing.startswith("原植物") or trailing.startswith("原动物"):
            growth_habits.append(trailing)
        else:
            producing_areas.append(trailing)

    for idx, sent in enumerate(sents):
        if idx == 0:
            osrc, mpart, trail = split_first_sentence_origin(sent)
            if osrc:
                origin_sources.append(osrc)
            if mpart:
                medicinal_parts.append(mpart)
            route_trailing(trail)
            continue

        # Multi-source continuation sentences (e.g. 乌头 / 牛膝), excluding growth habit sentences
        if (
            not seen_nf
            and not sent.startswith(("原植物", "原动物", "原矿物", "原药材"))
            and not any(k in sent for k in ("寄生", "喜阳", "喜阴", "耐寒", "耐旱", "野生在"))
            and re.match(
                r"^[\u4e00-\u9fff]{1,8}(?:为|系).*(?:植物|动物|矿物|真菌|根|茎|叶|花|果|核|壳)",
                sent,
            )
        ):
            osrc, mpart, trail = split_first_sentence_origin(sent)
            if osrc:
                origin_sources.append(osrc)
            if mpart and mpart not in medicinal_parts:
                medicinal_parts.append(mpart)
            route_trailing(trail)
            continue

        # Clinical names
        if (
            sent.startswith("临床")
            or "临床用名" in sent
            or sent.startswith("饮片分")
            or sent.startswith("饮片名称")
            or "饮片名称" in sent
            or sent.startswith("临床上习惯")
        ):
            clinical_list.append(sent)
            continue

        # Check multi-part flavor/nature/meridian/efficacy combined sentence
        has_flavor_nature = bool(
            re.search(r"(?:(?:气?味|性)[辛甘苦酸咸淡涩微大少有小毒无毒、，\s]*[，,]?\s*性|性[寒热温凉平微大、，\s]*[，,]?\s*味|(?:^|[，,；\s])(?:微|大)?[辛甘苦酸咸淡涩](?:[、，](?:微|大)?[辛甘苦酸咸淡涩])*[，,]\s*性[寒热温凉平微大])", sent)
            or re.match(r"^(?:[\u4e00-\u9fff]{1,6})?[味性][辛甘苦酸咸淡涩]", sent)
            or re.match(r"^性[寒热温凉平微大]", sent)
        )

        if has_flavor_nature:
            m_mer = re.search(r"[，,;；]\s*((?:主?归|入)[^，。；]*?经)(?:[，,;；](.*))?$", sent)
            if m_mer:
                nf_part = sent[: m_mer.start()].strip("，,;； ")
                mer_part = m_mer.group(1).strip("，,;； ")
                rest = (m_mer.group(2) or "").strip("，,;； ")
                nature_flavors.append(nf_part)
                meridians_list.append(mer_part)
                seen_nf = True
                seen_mer = True
                if rest:
                    rest_clean = re.sub(r"^(?:功效|功能)[：:为]?\s*", "", rest).strip()
                    efficacies.append(rest_clean)
                    seen_eff = True
            else:
                m_eff = re.search(r"[，,;；]\s*((?:功效|功能).*)$", sent)
                if m_eff:
                    nature_flavors.append(sent[: m_eff.start()].strip("，,;； "))
                    efficacies.append(re.sub(r"^(?:功效|功能)[：:为]?\s*", "", m_eff.group(1)).strip())
                    seen_nf = True
                    seen_eff = True
                else:
                    nature_flavors.append(sent)
                    seen_nf = True
            continue

        # Meridians sentence
        if re.match(r"^(?:主?归|入)[^。]*经", sent):
            m_eff = re.search(r"[，,;；]\s*((?:功效|功能).*)$", sent)
            if m_eff:
                meridians_list.append(sent[: m_eff.start()].strip("，,;； "))
                efficacies.append(re.sub(r"^(?:功效|功能)[：:为]?\s*", "", m_eff.group(1)).strip())
                seen_mer = True
                seen_eff = True
            else:
                meridians_list.append(sent)
                seen_mer = True
            continue

        # Efficacy sentence
        if sent.startswith("功效") or sent.startswith("功能") or (seen_nf and "功效" in sent[:10]):
            efficacies.append(re.sub(r"^(?:功效|功能)[：:为]?\s*", "", sent).strip())
            seen_eff = True
            continue

        # Growth habits
        if not seen_nf and (
            sent.startswith("原植物")
            or sent.startswith("原动物")
            or sent.startswith("原矿物")
            or sent.startswith("原药材")
            or sent.startswith("喜")
            or sent.startswith("生长于")
            or sent.startswith("野生于")
            or sent.startswith("野生在")
            or sent.startswith("适宜")
            or "生于" in sent
            or "为兼性寄生菌" in sent
            or "最宜生长" in sent
            or "以土层" in sent
            or "耐寒" in sent
            or "耐旱" in sent
            or "栖息" in sent
            or "生活于" in sent
        ):
            if "主产" in sent or "广为栽培" in sent or "各地均产" in sent:
                m_hab = re.search(r"[，,]\s*((?:生于|喜|以|耐|生长于).*)$", sent)
                if m_hab:
                    producing_areas.append(sent[: m_hab.start()].strip("，, "))
                    growth_habits.append(m_hab.group(1).strip())
                else:
                    producing_areas.append(sent)
            else:
                growth_habits.append(sent)
            continue

        if sent.startswith("生于"):
            m_prod = re.search(r"[，,]\s*((?:全国|各地|主产).*)$", sent)
            if m_prod:
                growth_habits.append(sent[: m_prod.start()].strip("，, "))
                producing_areas.append(m_prod.group(1).strip())
            else:
                growth_habits.append(sent)
            continue

        # Producing areas
        if not seen_nf and (
            "主产" in sent
            or "均产" in sent
            or "各地" in sent
            or "生产" in sent
            or "有产" in sent
            or "野生" in sent
            or "栽培" in sent
            or "分布" in sent
            or "出产" in sent
            or "产于" in sent
            or "加工" in sent
        ):
            # Check if it also includes inline growth habit after comma
            m_hab = re.search(r"[，,]\s*((?:原植物|原动物|生于|喜|耐).*)$", sent)
            if m_hab:
                producing_areas.append(sent[: m_hab.start()].strip("，, "))
                growth_habits.append(m_hab.group(1).strip())
            else:
                producing_areas.append(sent)
            continue

        # Fallbacks
        if not seen_nf:
            if any(k in sent for k in ["习称", "别名", "前者", "后者", "又称", "简称", "主含", "经加工", "凝结"]):
                origin_sources.append(sent)
            elif any(k in sent for k in ["气候", "土壤", "海拔", "山区", "山坡", "阴湿", "阳", "林", "草", "砂质", "壤土"]):
                growth_habits.append(sent)
            else:
                producing_areas.append(sent)
        else:
            efficacies.append(sent)

    # Fix 五倍子 double clinical name typo
    if not efficacies and len(clinical_list) >= 2:
        first_c = clinical_list.pop(0)
        efficacies.append(re.sub(r"^临床用名[有为]?\s*", "", first_c).strip())

    # If medicinal_part empty for minerals, note mineral body if appropriate? Leave empty or extract
    nature_flavor = "；".join(nature_flavors)
    meridians_raw = "；".join(meridians_list)
    efficacy = "。".join(efficacies)
    clinical_names = "。".join(clinical_list)

    natures, flavors = extract_natures_and_flavors(nature_flavor)
    meridians = extract_meridians(meridians_raw)

    return {
        "originType": origin_type,
        "originSource": "。".join(origin_sources),
        "medicinalPart": "、".join(medicinal_parts),
        "producingAreas": "。".join(producing_areas) + ("。" if producing_areas else ""),
        "growthHabits": "。".join(growth_habits) + ("。" if growth_habits else ""),
        "natureFlavor": nature_flavor,
        "natures": natures,
        "flavors": flavors,
        "meridiansRaw": meridians_raw,
        "meridians": meridians,
        "efficacy": efficacy,
        "clinicalNames": clinical_names,
        "rawOverview": overview,
    }


def split_inline_books(para: str):
    escaped_books = "|".join(re.escape(b) for b in CORE_BOOKS_CHRONOLOGICAL)
    pattern = re.compile(rf"(?<=[。！？；\s])((?:{escaped_books})[：:]?)")
    parts = pattern.split(para)
    if len(parts) == 1:
        return [para]
    result = []
    if parts[0].strip():
        result.append(parts[0].strip())
    for i in range(1, len(parts), 2):
        book_head = parts[i]
        body = parts[i + 1] if i + 1 < len(parts) else ""
        combined = (book_head + body).strip()
        if combined:
            result.append(combined)
    return result


def parse_classical_quotes(raw_paras):
    expanded = []
    for p in raw_paras:
        expanded.extend(split_inline_books(p))

    quotes = []
    current_book = None
    current_paras = []

    for p in expanded:
        matched_core = None
        rest = p
        for book in CORE_BOOKS_CHRONOLOGICAL:
            if p.startswith(book + "：") or p.startswith(book + ":"):
                matched_core = book
                rest = p[len(book) + 1 :].strip()
                break
            elif p.startswith(book) and len(p) > len(book):
                matched_core = book
                rest = p[len(book) :].strip()
                break
            elif p == book:
                matched_core = book
                rest = ""
                break

        if matched_core:
            if current_book is not None:
                quotes.append({"book": current_book, "paragraphs": current_paras})
            current_book = matched_core
            current_paras = [rest] if rest else []
        else:
            if current_book is None:
                m_any = re.match(r"^(《[^》]+》)[：:]?(.*)$", p)
                if m_any:
                    current_book = m_any.group(1)
                    body = m_any.group(2).strip()
                    current_paras = [body] if body else []
                else:
                    current_book = "按语辑录"
                    current_paras = [p]
            else:
                current_paras.append(p)

    if current_book is not None:
        quotes.append({"book": current_book, "paragraphs": current_paras})

    return quotes


def main():
    with zipfile.ZipFile(DOCX_PATH) as z:
        xml_content = z.read("word/document.xml")

    root = ET.fromstring(xml_content)
    ns = {"w": "http://schemas.openxmlformats.org/wordprocessingml/2006/main"}
    raw_paras = [
        "".join(t.text for t in p.findall(".//w:t", ns) if t.text).strip()
        for p in root.findall(".//w:p", ns)
    ]
    paras = []
    for raw in raw_paras:
        if not raw:
            continue
        cleaned = clean_text(raw)
        if not cleaned:
            continue
        if "淘中医网" in cleaned or "taozhy.com" in cleaned.lower():
            continue
        paras.append(cleaned)

    cat_intro_indices = [
        i
        for i, p in enumerate(paras)
        if i > 0 and p == f"{paras[i - 1]}简介" and len(paras[i - 1]) < 20
    ]
    first_cat_idx = cat_intro_indices[0] - 1

    xu_idx = paras.index("序")
    qianyan_idx = paras.index("前言")
    front_matter = [
        {
            "id": "xu",
            "title": "序",
            "subtitle": "北京中医药大学 颜正华",
            "paragraphs": paras[xu_idx + 1 : qianyan_idx],
        },
        {
            "id": "qianyan",
            "title": "前言",
            "subtitle": "《历代本草药性汇解》编写组",
            "paragraphs": paras[qianyan_idx + 1 : first_cat_idx],
        },
    ]

    categories = []
    herb_pat = re.compile(
        r"^([\u4e00-\u9fff、·（）\(\)]{1,20})[\(（](《[^》]+》[^\)）]*)[\)）]$"
    )

    herbs_raw = []
    seen_herb_blocks = {}

    for c_idx, intro_para_idx in enumerate(cat_intro_indices):
        cat_name_idx = intro_para_idx - 1
        cat_name = paras[cat_name_idx]
        next_cat_name_idx = (
            cat_intro_indices[c_idx + 1] - 1
            if c_idx + 1 < len(cat_intro_indices)
            else len(paras)
        )
        cat_slice = paras[intro_para_idx + 1 : next_cat_name_idx]

        herb_positions = [
            j for j, line in enumerate(cat_slice) if herb_pat.match(line)
        ]
        first_herb_pos = herb_positions[0] if herb_positions else len(cat_slice)
        cat_intro_paras = cat_slice[:first_herb_pos]

        cat_id = f"cat_{c_idx + 1:02d}"
        cat_obj = {
            "id": cat_id,
            "order": c_idx + 1,
            "name": cat_name,
            "intro": cat_intro_paras,
            "herbIds": [],
        }
        categories.append(cat_obj)

        for h_k, pos in enumerate(herb_positions):
            end_pos = (
                herb_positions[h_k + 1]
                if h_k + 1 < len(herb_positions)
                else len(cat_slice)
            )
            block = cat_slice[pos:end_pos]
            m_title = herb_pat.match(block[0])
            herb_name = m_title.group(1).strip()
            source_book = m_title.group(2).strip()

            if herb_name in seen_herb_blocks:
                prev_idx = seen_herb_blocks[herb_name]
                if len(block) > len(herbs_raw[prev_idx]["block"]):
                    herbs_raw[prev_idx] = {
                        "name": herb_name,
                        "sourceBook": source_book,
                        "categoryId": cat_id,
                        "categoryName": cat_name,
                        "block": block,
                    }
                continue

            seen_herb_blocks[herb_name] = len(herbs_raw)
            herbs_raw.append(
                {
                    "name": herb_name,
                    "sourceBook": source_book,
                    "categoryId": cat_id,
                    "categoryName": cat_name,
                    "block": block,
                }
            )

    herbs = []
    cat_map = {c["id"]: c for c in categories}
    book_to_herb_ids = defaultdict(list)

    for idx, item in enumerate(herbs_raw):
        herb_id = f"herb_{idx + 1:03d}"
        name = item["name"]
        block = item["block"]
        cat_id = item["categoryId"]
        cat_name = item["categoryName"]
        cat_map[cat_id]["herbIds"].append(herb_id)

        hc_pos = block.index("【本草汇言】") if "【本草汇言】" in block else None
        mr_pos = block.index("【现代药理研究】") if "【现代药理研究】" in block else None

        first_marker = min(
            [p for p in [hc_pos, mr_pos, len(block)] if p is not None]
        )
        overview_raw = "\n".join(block[1:first_marker]).strip()
        overview_parsed = parse_overview(name, overview_raw)

        if hc_pos is not None:
            hc_end = mr_pos if mr_pos is not None else len(block)
            classical_quotes = parse_classical_quotes(block[hc_pos + 1 : hc_end])
        else:
            classical_quotes = []

        for q in classical_quotes:
            if herb_id not in book_to_herb_ids[q["book"]]:
                book_to_herb_ids[q["book"]].append(herb_id)

        if mr_pos is not None:
            pharma_lines = []
            for p in block[mr_pos + 1 :]:
                cleaned_p = re.sub(r"^[·•●\-]\s*", "", p).strip()
                if cleaned_p:
                    pharma_lines.append(cleaned_p)
        else:
            pharma_lines = []

        pinyin_info = compute_pinyin_info(name)

        herbs.append(
            {
                "id": herb_id,
                "order": idx + 1,
                "name": name,
                "sourceBook": item["sourceBook"],
                "categoryId": cat_id,
                "categoryName": cat_name,
                **pinyin_info,
                **overview_parsed,
                "classicalQuotes": classical_quotes,
                "pharmacology": pharma_lines,
            }
        )

    classical_books = []
    seen_books = set()
    for b in CORE_BOOKS_CHRONOLOGICAL:
        if b in book_to_herb_ids:
            classical_books.append(
                {
                    "name": b,
                    "herbCount": len(book_to_herb_ids[b]),
                    "herbIds": book_to_herb_ids[b],
                }
            )
            seen_books.add(b)
    for b, hids in book_to_herb_ids.items():
        if b not in seen_books:
            classical_books.append(
                {
                    "name": b,
                    "herbCount": len(hids),
                    "herbIds": hids,
                }
            )

    output = {
        "meta": {
            "title": "历代本草药性汇解",
            "totalHerbs": len(herbs),
            "totalCategories": len(categories),
            "totalCoreClassicalBooks": len(classical_books),
        },
        "frontMatter": front_matter,
        "categories": categories,
        "classicalBooks": classical_books,
        "herbs": herbs,
    }

    os.makedirs(os.path.dirname(OUT_APP_JSON), exist_ok=True)
    with open(OUT_APP_JSON, "w", encoding="utf-8") as f:
        json.dump(output, f, ensure_ascii=False, separators=(",", ":"))
    with open(OUT_ROOT_JSON, "w", encoding="utf-8") as f:
        json.dump(output, f, ensure_ascii=False, indent=2)

    print("=== PARSE AUDIT REPORT ===")
    print(f"Total categories: {len(categories)}")
    print(f"Total unique herbs: {len(herbs)}")
    print(f"Total classical books indexed: {len(classical_books)}")
    missing_fields = defaultdict(list)
    for h in herbs:
        for field in [
            "originSource",
            "medicinalPart",
            "producingAreas",
            "growthHabits",
            "natureFlavor",
            "meridiansRaw",
            "efficacy",
        ]:
            if not h[field]:
                missing_fields[field].append(h["name"])

    print("\nMissing overview subfields:")
    for f, names in missing_fields.items():
        print(f"  {f}: {len(names)} -> {names}")

    dumped = json.dumps(output, ensure_ascii=False)
    assert len(categories) == 17
    assert len(herbs) == 342
    assert not re.search(r"&(?:#x?[0-9a-fA-F]+|[a-zA-Z]+);", dumped)
    assert not re.search(r"</?(?:sub|sup|ol|ul|li|br|p)[^>]*>", dumped, re.I)
    assert "淘中医网" not in dumped
    print("All data assertions PASSED!")


if __name__ == "__main__":
    main()
