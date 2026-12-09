#!@python@
import os
import sys

PROGRAM_DIR = "@program@"
PIPE = "yurice-office"
PDF_FILTERS = {
    "com.sun.star.presentation.PresentationDocument": "impress_pdf_Export",
    "com.sun.star.drawing.DrawingDocument": "draw_pdf_Export",
    "com.sun.star.sheet.SpreadsheetDocument": "calc_pdf_Export",
}


def real_libreoffice():
    this_file = os.path.realpath(__file__)
    for directory in os.environ.get("PATH", "").split(os.pathsep):
        candidate = os.path.join(directory, "libreoffice")
        if os.access(candidate, os.X_OK) and os.path.realpath(candidate) != this_file:
            return candidate
    sys.exit("libreoffice is not installed")


def convert(source, outdir):
    sys.path.insert(0, PROGRAM_DIR)
    os.environ.setdefault("URE_BOOTSTRAP", f"vnd.sun.star.pathname:{PROGRAM_DIR}/fundamentalrc")
    import uno
    from com.sun.star.beans import PropertyValue

    def properties(**values):
        return tuple(PropertyValue(Name=name, Value=value) for name, value in values.items())

    local = uno.getComponentContext()
    resolver = local.ServiceManager.createInstanceWithContext("com.sun.star.bridge.UnoUrlResolver", local)
    office = resolver.resolve(f"uno:pipe,name={PIPE};urp;StarOffice.ComponentContext")
    desktop = office.ServiceManager.createInstanceWithContext("com.sun.star.frame.Desktop", office)

    stem = os.path.splitext(os.path.basename(source))[0]
    target = os.path.join(outdir, stem + ".pdf")
    document = desktop.loadComponentFromURL(
        uno.systemPathToFileUrl(os.path.abspath(source)), "_blank", 0, properties(Hidden=True, ReadOnly=True)
    )
    try:
        pdf_filter = next(
            (name for service, name in PDF_FILTERS.items() if document.supportsService(service)), "writer_pdf_Export"
        )
        document.storeToURL(uno.systemPathToFileUrl(os.path.abspath(target)), properties(FilterName=pdf_filter))
    finally:
        document.close(True)


arguments = sys.argv[1:]
if len(arguments) == 5 and arguments[:2] == ["--convert-to", "pdf"] and arguments[2] == "--outdir":
    try:
        convert(arguments[4], arguments[3])
        sys.exit(0)
    except Exception as error:
        print(f"yurice-office is not reachable, starting libreoffice instead: {error}", file=sys.stderr)

os.execv(real_libreoffice(), ["libreoffice", *arguments])
