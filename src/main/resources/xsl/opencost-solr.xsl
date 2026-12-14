<?xml version="1.0" encoding="UTF-8"?>

<!--
  Adds the Solr field "opencost" (value "true") to MODS objects containing openCost publication data.
  Used by the OAI set "openCost". Registered via MCR.URIResolver.xslImports.solr-document.
-->

<xsl:stylesheet version="1.0"
  xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:mods="http://www.loc.gov/mods/v3"
  xmlns:opencost="https://opencost.de"
  exclude-result-prefixes="xsl mods opencost">

  <xsl:import href="xslImport:solr-document:opencost-solr.xsl" />

  <xsl:template match="mycoreobject">
    <xsl:apply-imports />
    <xsl:if test="metadata/def.modsContainer/modsContainer/mods:mods/mods:extension[@type='openCost']/opencost:data/opencost:publication/opencost:cost_data">
      <field name="opencost">true</field>
    </xsl:if>
  </xsl:template>

</xsl:stylesheet>
