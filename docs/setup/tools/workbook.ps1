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
    param([Xml.XmlDocument] $Sheet, [Xml.XmlDocument] $PrimarySheet, [hashtable] $Cells, [hashtable] $OriginalCells)

    $selector = "//*[local-name()='dataValidation'][@sqref='G2' or *[local-name()='sqref' and text()='G2']]"
    if ($null -ne $Sheet.SelectSingleNode($selector)) {
        return
    }

    # Rally2 uses x14 validation, and WRC17 uses standard SpreadsheetML.
    $rule = $PrimarySheet.SelectSingleNode($selector)
    if ($null -eq $rule) {
        throw 'The setup template is missing the G2 language selector.'
    }
    $group = $Sheet.GetElementsByTagName('dataValidations', $rule.NamespaceURI).Item(0)
    if ($null -eq $group) {
        throw 'The selected surface is missing its language validation group.'
    }
    foreach ($address in 'F2', 'G2') {
        if ($OriginalCells[$address].HasAttribute('s')) {
            $Cells[$address].SetAttribute('s', $OriginalCells[$address].GetAttribute('s'))
        } else {
            $Cells[$address].RemoveAttribute('s')
        }
    }
    $null = $group.AppendChild($Sheet.ImportNode($rule, $true))
    $group.SetAttribute('count', [string] $group.GetElementsByTagName('dataValidation', $rule.NamespaceURI).Count)
}

function Move-SetupWorkbookLanguageReference {
    param([string] $Formula, [string] $Selected)

    # Match Excel string literals first so only formula references are changed.
    $pattern = '"(?:[^"]|"")*"|(?<![\w.\]])(?:Tarmac|''Tarmac''|ICE|''ICE'')!(?=\$?G\$?2(?![\w.]))'
    return [regex]::Replace($Formula, $pattern, {
        param($match)
        if ($match.Value.StartsWith('"')) { return $match.Value }
        return "'$Selected'!"
    }, [Text.RegularExpressions.RegexOptions]::IgnoreCase)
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
        [Parameter(Mandatory)] [string] $OutputPath,
        $Measurement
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
    $primary = if ($Measurement.model -eq 'rally1') { 'ICE' } else { 'Tarmac' }
    $selected = if ($Measurement.model -eq 'rally1') {
        if (!$Measurement.hybrid) { 'ICE' } elseif ($Surface -eq 'gravel') { 'HY Gravel' } else { 'HY Tarmac' }
    } elseif ($Surface -eq 'gravel') { 'Gravel' } else { 'Tarmac' }
    $retained = @{ $selected = 0; Locale = 1 }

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
        if ($primary -cnotin $names -or $selected -cnotin $names -or 'Locale' -cnotin $names) {
            throw "Unexpected setup template sheets: $($names -join ', ')"
        }

        $paths = @{}
        $retainedIndices = @{}
        $removedParts = [Collections.Generic.HashSet[string]]::new([StringComparer]::Ordinal)
        for ($index = 0; $index -lt $sheets.Count; $index++) {
            $sheet = $sheets[$index]
            $name = $names[$index]
            $relationship = $byId[$sheet.GetAttribute('id', $relationshipNs)]
            if ($null -eq $relationship -or -not $relationship.GetAttribute('Type').EndsWith('/worksheet')) {
                throw "The setup template is missing the worksheet relationship for $name."
            }
            $partUri = [uri]::new($workbookUri, $relationship.GetAttribute('Target'))
            $part = $partUri.GetComponents([UriComponents]::Path, [UriFormat]::Unescaped)
            $paths[$name] = $part
            if ($retained.ContainsKey($name)) {
                $retainedIndices[$index] = $retained[$name]
                continue
            }
            $null = $sheet.ParentNode.RemoveChild($sheet)
            $null = $relationship.ParentNode.RemoveChild($relationship)
            $null = $removedParts.Add($part)
            $partName = $part.LastIndexOf('/') + 1
            $null = $removedParts.Add($part.Insert($partName, '_rels/') + '.rels')
        }
        $surfaceSheet = $sheets[[Array]::IndexOf($names, $selected)]
        $localeSheet = $sheets[[Array]::IndexOf($names, 'Locale')]
        $null = $localeSheet.ParentNode.InsertBefore($surfaceSheet, $localeSheet)
        $surfaceSheet.RemoveAttribute('state')
        if ($localeSheet.GetAttribute('state') -ne 'veryHidden') {
            $localeSheet.SetAttribute('state', 'hidden')
        }

        # Excel can save a calculation chain using the old sheet IDs and formulas.
        foreach ($relationship in @($rels.GetElementsByTagName('Relationship', $packageRelationshipNs))) {
            if ($relationship.GetAttribute('Type').EndsWith('/calcChain')) {
                $partUri = [uri]::new($workbookUri, $relationship.GetAttribute('Target'))
                $null = $removedParts.Add($partUri.GetComponents([UriComponents]::Path, [UriFormat]::Unescaped))
                $null = $relationship.ParentNode.RemoveChild($relationship)
            }
        }
        foreach ($part in @($types.GetElementsByTagName('Override', $contentTypesNs))) {
            if ($removedParts.Contains($part.GetAttribute('PartName').TrimStart('/'))) {
                $null = $part.ParentNode.RemoveChild($part)
            }
        }

        $droppedReferences = foreach ($name in $names) {
            if (-not $retained.ContainsKey($name)) {
                [regex]::Escape($name)
                [regex]::Escape("'" + $name.Replace("'", "''") + "'")
            }
        }
        $droppedPattern = '(?<![\w.\]])(?:' + ($droppedReferences -join '|') + ')!'
        foreach ($name in @($book.GetElementsByTagName('definedName', $main))) {
            if ($name.HasAttribute('localSheetId')) {
                $index = [int] $name.GetAttribute('localSheetId')
                if (-not $retainedIndices.ContainsKey($index)) {
                    $null = $name.ParentNode.RemoveChild($name)
                    continue
                }
                $name.SetAttribute('localSheetId', [string] $retainedIndices[$index])
            }
            if ($selected -ne $primary) {
                $name.InnerText = Move-SetupWorkbookLanguageReference -Formula $name.InnerText -Selected $selected
            }
            if (($name.InnerText -replace '"(?:[^"]|"")*"', '') -match $droppedPattern) {
                $null = $name.ParentNode.RemoveChild($name)
            }
        }
        $definedNames = $book.GetElementsByTagName('definedNames', $main).Item(0)
        if ($null -ne $definedNames -and $definedNames.GetElementsByTagName('definedName', $main).Count -eq 0) {
            $null = $definedNames.ParentNode.RemoveChild($definedNames)
        }
        foreach ($view in $book.GetElementsByTagName('workbookView', $main)) {
            $view.SetAttribute('activeTab', '0')
            $view.SetAttribute('firstSheet', '0')
        }
        $calcPr = $book.GetElementsByTagName('calcPr', $main).Item(0)
        if ($null -ne $calcPr) {
            $calcPr.SetAttribute('fullCalcOnLoad', '1')
        }

        $sheet = Read-SetupWorkbookXml -Archive $source -Part $paths[$selected]
        $locale = Read-SetupWorkbookXml -Archive $source -Part $paths['Locale']
        $modified = @{
            $workbookPart = $book
            $relationshipsPart = $rels
            $contentTypesPart = $types
            $paths[$selected] = $sheet
            $paths['Locale'] = $locale
        }
        $cells = Get-SetupWorkbookCells -Sheet $sheet
        $primarySheet = $sheet
        $originalCells = $cells
        if ($selected -ne $primary) {
            $primarySheet = Read-SetupWorkbookXml -Archive $source -Part $paths[$primary]
            $originalCells = Get-SetupWorkbookCells -Sheet $primarySheet
            foreach ($retainedSheet in $sheet, $locale) {
                foreach ($formula in $retainedSheet.GetElementsByTagName('f', $main)) {
                    if ($formula.InnerText.Contains('!')) {
                        $formula.InnerText = Move-SetupWorkbookLanguageReference -Formula $formula.InnerText -Selected $selected
                    }
                }
            }
        }
        foreach ($view in $sheet.GetElementsByTagName('sheetView', $main)) {
            $view.SetAttribute('tabSelected', '1')
            $view.SetAttribute('topLeftCell', 'A1')
        }
        foreach ($view in $locale.GetElementsByTagName('sheetView', $main)) {
            $view.RemoveAttribute('tabSelected')
        }
        Restore-SetupWorkbookLanguageSelector -Sheet $sheet -PrimarySheet $primarySheet -Cells $cells -OriginalCells $originalCells
        $language = Get-SetupWorkbookLanguage -Archive $source -Cell $originalCells['G2']

        if ($Measurement) {
            $labels = Get-SetupWorkbookCells -Sheet $locale
            $summary = @{
                3 = @('Equal weight for low and high tyre phase medians. Rolling speed is a separate reference.',
                      '轮胎按停位分为高、低两组，两组中位数各占一半。滑行数据只作对照。')
                5 = @($Values.B2, $Values.B2)
                6 = @(('Low: {0}, high: {1}. Node mass: {2:F0} kg. Samples at 14.8–15.2 km/h: {3}.' -f $Measurement.lowN, $Measurement.highN, $Measurement.mass_kg, $Measurement.rollingN),
                      ('低组 {0} 次，高组 {1} 次。整车节点质量 {2:F0} kg。14.8–15.2 km/h 采样 {3} 次。' -f $Measurement.lowN, $Measurement.highN, $Measurement.mass_kg, $Measurement.rollingN))
            }
            foreach ($row in $summary.Keys) {
                $pair = $summary[$row]
                Set-SetupWorkbookCell -Cell $labels["A$row"] -Value $pair[0]
                Set-SetupWorkbookCell -Cell $labels["B$row"] -Value $pair[1]
                $cache = if ($language -eq 'English') { $pair[0] } else { $pair[1] }
                Set-SetupWorkbookCell -Cell $labels["C$row"] -Value $cache -Formula $labels["C$row"].f
            }
        }

        $noteAddress = if ($cells['F43'].GetElementsByTagName('f', $main).Count) { 'D45' } else { 'D44' }
        Set-SetupWorkbookCell -Cell $cells['F2'] -Value '语言 / Language'
        Set-SetupWorkbookCell -Cell $cells['G2'] -Value $language
        foreach ($field in $Values.GetEnumerator()) {
            $address = [string] $field.Key
            if (-not $cells.ContainsKey($address)) {
                throw "The setup template is missing cell $address."
            }
            $formula = ''
            # Preserve the template's pressure and balance formulas, updating their numeric caches.
            $existing = $cells[$address].GetElementsByTagName('f', $main).Item(0)
            if ($existing -and $field.Value -isnot [string]) {
                $formula = $existing.InnerText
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
                    if ($removedParts.Contains($part)) {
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
