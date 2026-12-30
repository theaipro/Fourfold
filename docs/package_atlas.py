from pathlib import Path
import fitz, re, json, zipfile
base=Path(__file__).resolve().parent
root=base.parent
titles=json.loads(re.search(r"const TITLES=(.+)",(root/"book.gd").read_text(encoding="utf-8"))[1])
out=base/"Fourfold-Style-Book.pdf"
doc=fitz.open()
urls=["https://www.englandboxing.org/wp-content/uploads/2026/02/EB_Boxing-Coaching-Handbook-Part-1_09_02_26.pdf#page=88","https://doi.org/10.1371/journal.pone.0182645","https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2018.00025/full","https://judo.ijf.org/techniques/Tsuri-goshi","https://www.netflix.com/tudum/articles/what-is-bending-avatar-last-airbender"]
with zipfile.ZipFile(base/"Individual-Sheets.zip","w",zipfile.ZIP_DEFLATED) as archive:
    for i,title in enumerate(titles):
        img=base/"sheets"/f"{i+1:02}.png"
        archive.write(img,f"{i+1:02} - {title}.png")
        pg=doc.new_page(width=960,height=540)
        pg.insert_image(pg.rect,filename=str(img))
        if i==15:
            for j,url in enumerate(urls):
                pg.insert_link({"kind":fitz.LINK_URI,"from":fitz.Rect(35,145+j*56,920,200+j*56),"uri":url})
doc.set_toc([[1,f"{i+1:02}   {title}",i+1] for i,title in enumerate(titles)])
doc.set_metadata({"title":"Fourfold | 2D combat and art atlas","author":"Fourfold"})
doc.save(out,garbage=4,deflate=True)
doc.close()
doc=fitz.open(out)
assert len(doc)==17 and len(doc.get_toc())==17 and len(doc[15].get_links())==5
print(len(doc),out.stat().st_size)
for row in range(4):
    pages=fitz.open()
    pg=pages.new_page(width=1260,height=710)
    for j in range(4):
        x=j%2*630
        y=j//2*355
        pg.show_pdf_page(fitz.Rect(x,y,x+626,y+352),doc,row*4+j)
    pg.get_pixmap().save(root/".tools"/f"plates{row}.png")
    pages.close()



