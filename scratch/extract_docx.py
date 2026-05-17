import xml.etree.ElementTree as ET
import sys

def extract_text(xml_file):
    try:
        tree = ET.parse(xml_file)
        root = tree.getroot()
        
        # Word XML namespaces
        ns = {'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main'}
        
        texts = []
        for p in root.findall('.//w:p', ns):
            p_text = ""
            for t in p.findall('.//w:t', ns):
                if t.text:
                    p_text += t.text
            if p_text:
                texts.append(p_text)
        
        return "\n".join(texts)
    except Exception as e:
        return str(e)

if __name__ == "__main__":
    import io
    sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')
    file_path = "c:\\Users\\zined\\Documents\\GitHub\\ADHD-CHAIRE\\assets\\SOLUTION_EXTRACTED\\word\\document.xml"
    print(extract_text(file_path))
