function Read-SetupWorkbookXml {
    param([IO.Compression.ZipArchive] $Archive, [string] $Part)

    $entry = $Archive.GetEntry($Part)
    if ($null -eq $entry) {
        throw "The setup template is missing $Part."
    }

    $document = [Xml.XmlDocument]::new()
    $document.PreserveWhitespace = $true
    $document.XmlResolver = $null
    $stream = $entry.Open()
    try {
        $document.Load($stream)
    } finally {
        $stream.Dispose()
    }
    return ,$document
}

function Get-SetupWorkbookCells {
    param([Xml.XmlDocument] $Sheet)

    $cells = @{}
    foreach ($cell in $Sheet.GetElementsByTagName('c', $Sheet.DocumentElement.NamespaceURI)) {
        $cells[$cell.GetAttribute('r')] = $cell
    }
    return $cells
}

function Add-SetupWorkbookCellElement {
    param([Xml.XmlElement] $Parent, [string] $Name, [string] $Text)

    $element = $Parent.OwnerDocument.CreateElement($Parent.Prefix, $Name, $Parent.NamespaceURI)
    if ($PSBoundParameters.ContainsKey('Text')) {
        $element.InnerText = $Text
        if ($Text -match '^\s|\s$') {
            $null = $element.SetAttribute('space', 'http://www.w3.org/XML/1998/namespace', 'preserve')
        }
    }
    $null = $Parent.AppendChild($element)
    return ,$element
}

function Format-SetupWorkbookNumber {
    param($Value, [string] $Address)

    $culture = [Globalization.CultureInfo]::InvariantCulture
    if ($Value -is [double] -or $Value -is [single]) {
        if ([double]::IsNaN($Value) -or [double]::IsInfinity($Value)) {
            throw "Invalid setup value for $($Address): $Value"
        }
        return $Value.ToString('R', $culture)
    }

    if ($null -ne $Value -and [Type]::GetTypeCode($Value.GetType()) -in @(
        'Decimal', 'Int16', 'Int32', 'Int64', 'UInt16', 'UInt32', 'UInt64', 'Byte', 'SByte'
    )) {
        return $Value.ToString($culture)
    }
    throw "Invalid setup value for $($Address): $Value"
}

function Set-SetupWorkbookCell {
    param([Xml.XmlElement] $Cell, $Value, [string] $Formula)

    foreach ($child in @($Cell.ChildNodes)) {
        if ($child.NamespaceURI -eq $Cell.NamespaceURI -and $child.LocalName -in 'f', 'v', 'is') {
            $null = $Cell.RemoveChild($child)
        }
    }

    if ($Value -is [string]) {
        if (-not $Formula) {
            $Cell.SetAttribute('t', 'inlineStr')
            $inline = Add-SetupWorkbookCellElement -Parent $Cell -Name 'is'
            $null = Add-SetupWorkbookCellElement -Parent $inline -Name 't' -Text $Value
            return
        }
        $Cell.SetAttribute('t', 'str')
        $text = $Value
    } else {
        $Cell.SetAttribute('t', 'n')
        $text = Format-SetupWorkbookNumber -Value $Value -Address $Cell.GetAttribute('r')
    }

    if ($Formula) {
        $null = Add-SetupWorkbookCellElement -Parent $Cell -Name 'f' -Text $Formula
    }
    $null = Add-SetupWorkbookCellElement -Parent $Cell -Name 'v' -Text $text
}

function Restore-SetupWorkbookLanguageSelector {
    param([Xml.XmlDocument] $Sheet, [Xml.XmlDocument] $Tarmac, [hashtable] $Cells, [hashtable] $OriginalCells)

    foreach ($address in 'F2', 'G2') {
        $Cells[$address].SetAttribute('s', $OriginalCells[$address].GetAttribute('s'))
    }

    $selector = "//*[local-name()='dataValidation'][@sqref='G2' or *[local-name()='sqref' and text()='G2']]"
    if ($null -ne $Sheet.SelectSingleNode($selector)) {
        return
    }

    # Rally2 uses x14 validation, and WRC17 uses standard SpreadsheetML.
    $rule = $Tarmac.SelectSingleNode($selector)
    if ($null -eq $rule) {
        throw 'The setup template is missing the G2 language selector.'
    }
    $group = $Sheet.GetElementsByTagName('dataValidations', $rule.NamespaceURI).Item(0)
    if ($null -eq $group) {
        throw 'The selected surface is missing its language validation group.'
    }
    $null = $group.AppendChild($Sheet.ImportNode($rule, $true))
    $group.SetAttribute('count', [string] $group.GetElementsByTagName('dataValidation', $rule.NamespaceURI).Count)
}

function Get-SetupWorkbookLanguage {
    param([IO.Compression.ZipArchive] $Archive, [Xml.XmlElement] $Cell)

    $main = $Cell.NamespaceURI
    if ($Cell.GetAttribute('t') -eq 's') {
        $strings = Read-SetupWorkbookXml -Archive $Archive -Part 'xl/sharedStrings.xml'
        $index = [int] $Cell.GetElementsByTagName('v', $main).Item(0).InnerText
        $entry = $strings.GetElementsByTagName('si', $main).Item($index)
        return (($entry.GetElementsByTagName('t', $main) | ForEach-Object { $_.InnerText }) -join '')
    }
    if ($Cell.GetAttribute('t') -eq 'inlineStr') {
        return (($Cell.GetElementsByTagName('t', $main) | ForEach-Object { $_.InnerText }) -join '')
    }
    return $Cell.GetElementsByTagName('v', $main).Item(0).InnerText
}

function Format-SetupWorkbookFormulaText {
    param([string] $Text)

    return (($Text -split "\r\n?|\n" | ForEach-Object { '"' + $_.Replace('"', '""') + '"' }) -join '&CHAR(10)&')
}

function Write-SetupWorkbook {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)] [string] $Template,
        [Parameter(Mandatory)] [ValidateSet('tarmac', 'gravel')] [string] $Surface,
        [Parameter(Mandatory)] [System.Collections.IDictionary] $Values,
        [Parameter(Mandatory)] $Notes,
        [Parameter(Mandatory)] [string] $OutputPath
    )

    $ErrorActionPreference = 'Stop'
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $templatePath = [IO.Path]::GetFullPath($Template)
    $outputFullPath = [IO.Path]::GetFullPath($OutputPath)
    if ([string]::Equals($templatePath, $outputFullPath, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Choose an output separate from the setup template.'
    }

    $relationshipNs = 'http://schemas.openxmlformats.org/officeDocument/2006/relationships'
    $packageRelationshipNs = 'http://schemas.openxmlformats.org/package/2006/relationships'
    $contentTypesNs = 'http://schemas.openxmlformats.org/package/2006/content-types'
    $workbookPart = 'xl/workbook.xml'
    $relationshipsPart = 'xl/_rels/workbook.xml.rels'
    $contentTypesPart = '[Content_Types].xml'
    $workbookUri = [uri] 'https://package.invalid/xl/workbook.xml'
    $selected = 'Tarmac'
    $dropped = 'Gravel'
    if ($Surface -eq 'gravel') {
        $selected = 'Gravel'
        $dropped = 'Tarmac'
    }

    $source = [IO.Compression.ZipFile]::OpenRead($templatePath)
    try {
        $book = Read-SetupWorkbookXml -Archive $source -Part $workbookPart
        $rels = Read-SetupWorkbookXml -Archive $source -Part $relationshipsPart
        $types = Read-SetupWorkbookXml -Archive $source -Part $contentTypesPart
        $main = $book.DocumentElement.NamespaceURI
        $byId = @{}
        foreach ($relationship in $rels.GetElementsByTagName('Relationship', $packageRelationshipNs)) {
            $byId[$relationship.GetAttribute('Id')] = $relationship
        }

        $sheets = @($book.GetElementsByTagName('sheet', $main))
        $names = @($sheets | ForEach-Object { $_.GetAttribute('name') })
        if ($names.Count -ne 3 -or 'Tarmac' -cnotin $names -or 'Gravel' -cnotin $names -or 'Locale' -cnotin $names) {
            throw "Unexpected setup template sheets: $($names -join ', ')"
        }

        $paths = @{}
        foreach ($sheet in $sheets) {
            $name = $sheet.GetAttribute('name')
            $relationship = $byId[$sheet.GetAttribute('id', $relationshipNs)]
            $partUri = [uri]::new($workbookUri, $relationship.GetAttribute('Target'))
            $paths[$name] = $partUri.GetComponents([UriComponents]::Path, [UriFormat]::Unescaped)
            if ($name -eq $dropped) {
                $null = $sheet.ParentNode.RemoveChild($sheet)
                $null = $relationship.ParentNode.RemoveChild($relationship)
            }
        }
        $removedPart = '/' + $paths[$dropped]
        foreach ($part in @($types.GetElementsByTagName('Override', $contentTypesNs))) {
            if ($part.GetAttribute('PartName') -eq $removedPart) {
                $null = $part.ParentNode.RemoveChild($part)
            }
        }

        $droppedIndex = [Array]::IndexOf($names, $dropped)
        $selectedIndex = [Array]::IndexOf($names, $selected)
        foreach ($name in @($book.GetElementsByTagName('definedName', $main))) {
            if ($name.HasAttribute('localSheetId')) {
                $index = [int] $name.GetAttribute('localSheetId')
                if ($index -eq $droppedIndex) {
                    $null = $name.ParentNode.RemoveChild($name)
                } elseif ($index -eq $selectedIndex) {
                    $name.SetAttribute('localSheetId', '0')
                } else {
                    $name.SetAttribute('localSheetId', '1')
                }
            }
        }
        foreach ($view in $book.GetElementsByTagName('workbookView', $main)) {
            $view.SetAttribute('activeTab', '0')
            $view.SetAttribute('firstSheet', '0')
        }
        $book.GetElementsByTagName('calcPr', $main).Item(0).SetAttribute('fullCalcOnLoad', '1')

        $sheet = Read-SetupWorkbookXml -Archive $source -Part $paths[$selected]
        $modified = @{
            $workbookPart = $book
            $relationshipsPart = $rels
            $contentTypesPart = $types
            $paths[$selected] = $sheet
        }
        $cells = Get-SetupWorkbookCells -Sheet $sheet
        $tarmac = $sheet
        $originalCells = $cells
        if ($selected -ne 'Tarmac') {
            $tarmac = Read-SetupWorkbookXml -Archive $source -Part $paths['Tarmac']
            $originalCells = Get-SetupWorkbookCells -Sheet $tarmac
            $locale = Read-SetupWorkbookXml -Archive $source -Part $paths['Locale']
            foreach ($formula in $locale.GetElementsByTagName('f', $main)) {
                $formula.InnerText = $formula.InnerText.Replace('Tarmac!', 'Gravel!')
            }
            $modified[$paths['Locale']] = $locale
        }
        foreach ($view in $sheet.GetElementsByTagName('sheetView', $main)) {
            $view.SetAttribute('tabSelected', '1')
            $view.SetAttribute('topLeftCell', 'A1')
        }
        Restore-SetupWorkbookLanguageSelector -Sheet $sheet -Tarmac $tarmac -Cells $cells -OriginalCells $originalCells
        $language = Get-SetupWorkbookLanguage -Archive $source -Cell $originalCells['G2']

        $rearBias = 'F41'
        $noteAddress = 'D43'
        $wrcBias = $cells['F42'].GetElementsByTagName('f', $main).Item(0)
        if ($null -ne $wrcBias -and $wrcBias.InnerText -eq '1-D42') {
            $rearBias = 'F42'
            $noteAddress = 'D44'
        }
        Set-SetupWorkbookCell -Cell $cells['F2'] -Value '语言 / Language'
        Set-SetupWorkbookCell -Cell $cells['G2'] -Value $language
        foreach ($field in $Values.GetEnumerator()) {
            $address = [string] $field.Key
            if (-not $cells.ContainsKey($address)) {
                throw "The setup template is missing cell $address."
            }
            $formula = ''
            if ($address -eq $rearBias -and $field.Value -isnot [string]) {
                $formula = '1-D' + $address.Substring(1)
            }
            Set-SetupWorkbookCell -Cell $cells[$address] -Value $field.Value -Formula $formula
        }

        $zh = ([string] $Notes.zh) -replace '\r\n?', "`n"
        $en = ([string] $Notes.en) -replace '\r\n?', "`n"
        $noteFormula = 'IF($G$2="English",{0},{1})' -f (Format-SetupWorkbookFormulaText -Text $en), (Format-SetupWorkbookFormulaText -Text $zh)
        $note = $zh
        if ($language -eq 'English') {
            $note = $en
        }
        Set-SetupWorkbookCell -Cell $cells[$noteAddress] -Value $note -Formula $noteFormula

        $outputStream = [IO.File]::Open($outputFullPath, [IO.FileMode]::Create, [IO.FileAccess]::Write, [IO.FileShare]::None)
        try {
            $destination = [IO.Compression.ZipArchive]::new($outputStream, [IO.Compression.ZipArchiveMode]::Create)
            try {
                foreach ($entry in $source.Entries) {
                    $part = $entry.FullName
                    if ($part -eq $paths[$dropped]) {
                        continue
                    }
                    $copy = $destination.CreateEntry($part, [IO.Compression.CompressionLevel]::Optimal)
                    $copy.LastWriteTime = $entry.LastWriteTime
                    $targetStream = $copy.Open()
                    try {
                        if ($modified.ContainsKey($part)) {
                            $modified[$part].Save($targetStream)
                        } else {
                            $inputStream = $entry.Open()
                            try {
                                $inputStream.CopyTo($targetStream)
                            } finally {
                                $inputStream.Dispose()
                            }
                        }
                    } finally {
                        $targetStream.Dispose()
                    }
                }
            } finally {
                $destination.Dispose()
            }
        } finally {
            $outputStream.Dispose()
        }
    } finally {
        $source.Dispose()
    }
}
