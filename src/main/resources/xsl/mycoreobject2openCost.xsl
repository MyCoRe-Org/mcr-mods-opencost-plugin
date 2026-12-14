<?xml version="1.0" encoding="UTF-8"?>

<!--
  Exports a MyCoRe MODS object as openCost exchange record (https://opencost.de/opencost.xsd).
  Used for the OAI-PMH metadata format "openCost" in MIR and UBO:

    MIR: MCR.OAIDataProvider.OAI2.Adapter.RecordURIPattern=xslTransform:oai-{format}:mcrobject:{id}
         -> MCR.ContentTransformer.oai-openCost.Stylesheet=xsl/mycoreobject2openCost.xsl
    UBO: MCR.OAIDataProvider.OAI.Adapter.RecordURIPattern=xslStyle:mycoreobject2{format}:mcrobject:{id}
         -> this file is found by its name

  The OAI provider accepts a non-OAI root element as metadata, so no record/header wrapper is needed.

  Sources:
    - publication data stored by the editor:
        mods:extension[@type='openCost']/opencost:data/opencost:publication
      Only fields of the exchange format are exported, internal fields of openCost_intern
      (payment status, cost centre, gl account, manuscript id, ...) are dropped.
    - MODS: DOI or bibliographic information, secondary identifiers, publication type
    - configuration: institution, see MCR.OpenCost.Institution.* in mycore.properties

  The publication type is mapped from the genre category ID (mods:genre[@type='intern']/@valueURI).
  Applications can add or override mappings via MCR.URIResolver.xslIncludes.opencost with templates
    <xsl:template match="mods:mods[...]" mode="opencost.publication_type" priority="1">...</xsl:template>
-->

<xsl:stylesheet version="1.0"
  xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
  xmlns:mods="http://www.loc.gov/mods/v3"
  xmlns:opencost="https://opencost.de"
  exclude-result-prefixes="xsl mods">

<xsl:include href="xslInclude:opencost" />

<xsl:param name="WebApplicationBaseURL" />
<xsl:param name="MCR.OpenCost.Institution.ROR" />
<xsl:param name="MCR.OpenCost.Institution.Name" />
<xsl:param name="MCR.OpenCost.Institution.ShortName" />

<xsl:template match="/mycoreobject">
  <xsl:apply-templates select="." mode="opencost" />
</xsl:template>

<xsl:template match="mycoreobject" mode="opencost">
  <xsl:variable name="mods" select="metadata/def.modsContainer/modsContainer/mods:mods" />
  <xsl:variable name="publication" select="$mods/mods:extension[@type='openCost']/opencost:data/opencost:publication" />

  <opencost:data xsi:schemaLocation="https://opencost.de https://opencost.de/opencost.xsd">
    <opencost:publication>
      <xsl:apply-templates select="$mods" mode="opencost.primary_identifier" />
      <xsl:apply-templates select="$mods" mode="opencost.secondary_identifiers" />
      <xsl:call-template name="opencost.institution" />
      <opencost:publication_type>
        <xsl:apply-templates select="$mods" mode="opencost.publication_type" />
      </opencost:publication_type>
      <xsl:apply-templates select="$publication/opencost:external_costsplitting[string-length(normalize-space(.)) &gt; 0]" mode="opencost.export" />
      <!-- records without cost data (not in set "openCost") produce no cost_data, which is required by the schema -->
      <xsl:apply-templates select="$publication/opencost:cost_data" mode="opencost.export" />
    </opencost:publication>
  </opencost:data>
</xsl:template>

<!-- ========== identifiers ========== -->

<xsl:template match="mods:mods[mods:identifier[@type='doi']]" mode="opencost.primary_identifier">
  <opencost:primary_identifier>
    <opencost:doi>
      <xsl:value-of select="normalize-space(mods:identifier[@type='doi'][1])" />
    </opencost:doi>
  </opencost:primary_identifier>
</xsl:template>

<xsl:template match="mods:mods" mode="opencost.primary_identifier">
  <xsl:variable name="host" select="mods:relatedItem[@type='host'][1]" />
  <opencost:primary_identifier>
    <opencost:bibliographic_information>
      <opencost:Title>
        <xsl:value-of select="normalize-space(mods:titleInfo[not(@type)][1]/mods:title)" />
      </opencost:Title>
      <opencost:Publisher>
        <xsl:value-of select="normalize-space((mods:originInfo/mods:publisher|$host/mods:originInfo/mods:publisher)[1])" />
      </opencost:Publisher>
      <opencost:isPartOf>
        <xsl:value-of select="normalize-space($host/mods:titleInfo[not(@type)][1]/mods:title)" />
      </opencost:isPartOf>
    </opencost:bibliographic_information>
  </opencost:primary_identifier>
</xsl:template>

<xsl:template match="mods:mods" mode="opencost.secondary_identifiers">
  <opencost:secondary_identifiers>
    <opencost:id>
      <opencost:value>
        <xsl:value-of select="concat($WebApplicationBaseURL, 'receive/', ancestor::mycoreobject/@ID)" />
      </opencost:value>
      <opencost:type>local</opencost:type>
    </opencost:id>
    <xsl:for-each select="mods:identifier[@type='doi' or @type='hdl' or @type='handle' or @type='urn' or @type='isbn' or @type='pubmed' or @type='pmid' or @type='pmc' or @type='arxiv'][string-length(normalize-space(.)) &gt; 0]">
      <opencost:id>
        <opencost:value>
          <xsl:value-of select="normalize-space(.)" />
        </opencost:value>
        <opencost:type>
          <xsl:choose>
            <xsl:when test="@type='pubmed'">pmid</xsl:when>
            <xsl:when test="@type='hdl'">handle</xsl:when>
            <xsl:otherwise><xsl:value-of select="@type" /></xsl:otherwise>
          </xsl:choose>
        </opencost:type>
      </opencost:id>
    </xsl:for-each>
  </opencost:secondary_identifiers>
</xsl:template>

<xsl:template name="opencost.institution">
  <opencost:institution>
    <xsl:if test="string-length($MCR.OpenCost.Institution.ROR) &gt; 0">
      <opencost:id>
        <opencost:value><xsl:value-of select="$MCR.OpenCost.Institution.ROR" /></opencost:value>
        <opencost:type>ror</opencost:type>
      </opencost:id>
    </xsl:if>
    <xsl:if test="string-length($MCR.OpenCost.Institution.Name) &gt; 0">
      <opencost:name>
        <opencost:value><xsl:value-of select="$MCR.OpenCost.Institution.Name" /></opencost:value>
        <opencost:type>full</opencost:type>
      </opencost:name>
    </xsl:if>
    <xsl:if test="string-length($MCR.OpenCost.Institution.ShortName) &gt; 0">
      <opencost:name>
        <opencost:value><xsl:value-of select="$MCR.OpenCost.Institution.ShortName" /></opencost:value>
        <opencost:type>short</opencost:type>
      </opencost:name>
    </xsl:if>
  </opencost:institution>
</xsl:template>

<!-- ========== publication type: genre category ID (MIR mir_genres, UBO ubogenre) to COAR label ========== -->

<xsl:template match="mods:mods" mode="opencost.publication_type">
  <xsl:variable name="genre" select="substring-after(mods:genre[@type='intern'][1]/@valueURI, '#')" />
  <xsl:variable name="hostGenre" select="substring-after(mods:relatedItem[@type='host'][1]/mods:genre[@type='intern'][1]/@valueURI, '#')" />
  <xsl:choose>
    <xsl:when test="($genre='article') and ($hostGenre='proceedings')">conference paper</xsl:when>
    <xsl:when test="$genre='article'">journal article</xsl:when>
    <xsl:when test="$genre='review_article'">review article</xsl:when>
    <xsl:when test="$genre='erratum'">corrigendum</xsl:when>
    <xsl:when test="$genre='comment'">commentary</xsl:when>
    <xsl:when test="$genre='review'">book review</xsl:when>
    <xsl:when test="$genre='preprint'">preprint</xsl:when>
    <xsl:when test="$genre='chapter' or $genre='entry' or $genre='preface'">book part</xsl:when>
    <xsl:when test="$genre='book' or $genre='collection' or $genre='festschrift' or $genre='lexicon'">book</xsl:when>
    <xsl:when test="$genre='proceedings'">conference proceedings</xsl:when>
    <xsl:when test="$genre='poster' or $genre='poster_abstract'">conference poster</xsl:when>
    <xsl:when test="$genre='speech'">conference presentation</xsl:when>
    <xsl:when test="$genre='lecture'">lecture</xsl:when>
    <xsl:when test="$genre='dissertation'">doctoral thesis</xsl:when>
    <xsl:when test="$genre='master_thesis'">master thesis</xsl:when>
    <xsl:when test="$genre='bachelor_thesis'">bachelor thesis</xsl:when>
    <xsl:when test="$genre='thesis' or $genre='habilitation' or $genre='diploma_thesis' or $genre='magister_thesis'">thesis</xsl:when>
    <xsl:when test="$genre='journal' or $genre='special_issue' or $genre='issue'">journal</xsl:when>
    <xsl:when test="$genre='newspaper'">newspaper</xsl:when>
    <xsl:when test="$genre='blog' or $genre='blog_entry'">blog post</xsl:when>
    <xsl:when test="$genre='report'">report</xsl:when>
    <xsl:when test="$genre='researchpaper'">research report</xsl:when>
    <xsl:when test="$genre='workingpaper'">working paper</xsl:when>
    <xsl:when test="$genre='research_data'">dataset</xsl:when>
    <xsl:when test="$genre='software'">software</xsl:when>
    <xsl:when test="$genre='patent'">patent</xsl:when>
    <xsl:when test="$genre='oer' or $genre='teaching_material'">learning object</xsl:when>
    <xsl:otherwise>other</xsl:otherwise>
  </xsl:choose>
</xsl:template>

<!-- ========== cost data: copy only fields of the exchange format ========== -->

<xsl:template match="opencost:external_costsplitting|opencost:cost_data|opencost:part_of_contract|opencost:part_of_contract/opencost:primary_identifier|opencost:cost_data/opencost:invoice|opencost:amount_invoice|opencost:amounts_paid|opencost:amount_paid|opencost:dates" mode="opencost.export">
  <xsl:element name="opencost:{local-name()}">
    <xsl:apply-templates select="*" mode="opencost.export" />
    <xsl:if test="not(*)">
      <xsl:value-of select="normalize-space(.)" />
    </xsl:if>
  </xsl:element>
</xsl:template>

<!-- leaf fields of the exchange format -->
<xsl:template match="opencost:part_of_contract/opencost:group_id|opencost:part_of_contract/opencost:primary_identifier/opencost:value|opencost:part_of_contract/opencost:primary_identifier/opencost:type|opencost:invoice/opencost:invoice_number|opencost:invoice/opencost:creditor|opencost:dates/opencost:invoice|opencost:dates/opencost:paid|opencost:amount_invoice/opencost:amount|opencost:amount_invoice/opencost:currency|opencost:amount_paid/opencost:amount|opencost:amount_paid/opencost:currency|opencost:amount_paid/opencost:cost_type|opencost:amount_paid/opencost:vat" mode="opencost.export">
  <xsl:if test="string-length(normalize-space(.)) &gt; 0">
    <xsl:element name="opencost:{local-name()}">
      <xsl:value-of select="normalize-space(.)" />
    </xsl:element>
  </xsl:if>
</xsl:template>

<!-- everything else (openCost_intern fields) is not exported -->
<xsl:template match="*" mode="opencost.export" />

</xsl:stylesheet>
