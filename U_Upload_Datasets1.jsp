<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml">
<head>
<title>Upload Datasets</title>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8" />
<link href="css/style.css" rel="stylesheet" type="text/css" />
<link rel="stylesheet" type="text/css" href="css/coin-slider.css" />
<script type="text/javascript" src="js/cufon-yui.js"></script>
<script type="text/javascript" src="js/cufon-times.js"></script>
<script type="text/javascript" src="js/jquery-1.4.2.min.js"></script>
<script type="text/javascript" src="js/script.js"></script>
<script type="text/javascript" src="js/coin-slider.min.js"></script>
<style type="text/css">
.style2 {color: #009966}
.style3 {color: #FFFFFF}
.style4 {color: #FF0000}
</style>
</head>
<body>
<div class="main">
  <div class="header">
    <div class="header_resize">
      <div class="logo">
        <h1>Improving Digital Forensic Security A Secure Storage Model With Authentication and Optimal Key Generation Based Encryption</h1>
      </div>
      <div class="menu_nav">
        <ul>
          <% String user=(String)application.getAttribute("user"); %>
          <li><a href="U_Main.jsp"><span>Home</span></a></li>
          <li><a href="#"><span><%=user%></span></a></li>
          <li><a href="U_Login.jsp"><span>Logout</span></a></li>
        </ul>
      </div>
      <div class="clr"></div>
      <div class="slider">
        <div id="coin-slider"> 
          <a href="#"><img src="images/slide1.jpg" width="960" height="360" alt="" /></a> 
          <a href="#"><img src="images/slide2.jpg" width="960" height="360" alt="" /></a> 
          <a href="#"><img src="images/slide3.jpg" width="960" height="360" alt="" /></a> 
        </div>
        <div class="clr"></div>
      </div>
      <div class="clr"></div>
    </div>
  </div>

  <div class="content">
    <div class="content_resize">
      <div class="mainbar">
        <div class="article">
          <div class="clr"></div>
          <div class="post_content">

<%@page import="com.oreilly.servlet.MultipartRequest"%>
<%@page import="java.sql.*"%>
<%@page import="java.io.*"%>
<%@page import="java.util.*"%>
<%@page import="java.math.BigInteger"%>
<%@page import="java.security.*"%>
<%@page import="javax.crypto.*"%>
<%@page import="javax.crypto.spec.SecretKeySpec"%>
<%@page import="org.bouncycastle.util.encoders.Base64"%>
<%@page import="org.apache.poi.hssf.usermodel.*"%>
<%@page import="org.apache.poi.poifs.filesystem.POIFSFileSystem"%>
<%@page import="org.apache.poi.ss.usermodel.*"%>
<%@ include file="connect.jsp" %>
<%@ page import="com.oreilly.servlet.MultipartRequest" %>

<%
try {
    long stime = System.currentTimeMillis();

    String uploadPath = application.getRealPath("/") + "uploads";
    File uploadDir = new File(uploadPath);
    if (!uploadDir.exists()) uploadDir.mkdir();

    MultipartRequest m = new MultipartRequest(request, uploadPath, 10 * 1024 * 1024);
    String fname = m.getFilesystemName("fname");

    if (fname == null) {
        out.println("<h3 style='color:red'>No file selected! Please upload a valid Excel file.</h3>");
    } else {
        File uploadedFile = new File(uploadPath, fname);

        // Clear old data
        Statement stmt = connection.createStatement();
        stmt.executeUpdate("DELETE FROM datasets");
        stmt.executeUpdate("DELETE FROM backup");
        stmt.executeUpdate("DELETE FROM results");
        stmt.executeUpdate("DELETE FROM td");
        stmt.executeUpdate("DELETE FROM attacker");

        FileInputStream input = new FileInputStream(uploadedFile);
        POIFSFileSystem fs = new POIFSFileSystem(input);
        HSSFWorkbook wb = new HSSFWorkbook(fs);
        HSSFSheet sheet = wb.getSheetAt(0);

        connection.setAutoCommit(false);

        for (int i = 1; i <= sheet.getLastRowNum(); i++) {
            Row row = sheet.getRow(i);
            if (row == null) continue;

            String Pid  = (row.getCell(0) == null) ? "0" : row.getCell(0).toString().trim();
            String Dt   = (row.getCell(1) == null) ? "0" : row.getCell(1).toString().trim();
            String Post = (row.getCell(2) == null) ? "0" : row.getCell(2).toString().trim();

            // SHA-1 hash
            MessageDigest md = MessageDigest.getInstance("SHA1");
            md.update(Post.getBytes("UTF-8"));
            String h1 = new BigInteger(1, md.digest()).toString(16);

            // AES encryption
            String keys = "ef50a0ef2c3e3a5f"; // 16-byte key
            byte[] keyValue = keys.getBytes();
            Key key = new SecretKeySpec(keyValue, "AES");
            Cipher c = Cipher.getInstance("AES");
            c.init(Cipher.ENCRYPT_MODE, key);
            byte[] encVal = c.doFinal(Post.getBytes("UTF-8"));
            String encrypted = new String(Base64.encode(encVal));

            // Insert datasets
            PreparedStatement ps = connection.prepareStatement(
                "INSERT INTO datasets(Pid,Dt,Post,Hc) VALUES (?,?,?,?)");
            ps.setString(1, Pid);
            ps.setString(2, Dt);
            ps.setString(3, encrypted);
            ps.setString(4, h1);
            ps.executeUpdate();
            ps.close();

            // Insert backup
            PreparedStatement ps1 = connection.prepareStatement(
                "INSERT INTO backup(Pid,Dt,Post,Hc) VALUES (?,?,?,?)");
            ps1.setString(1, Pid);
            ps1.setString(2, Dt);
            ps1.setString(3, encrypted);
            ps1.setString(4, h1);
            ps1.executeUpdate();
            ps1.close();

            // Record performance
            long etime = System.currentTimeMillis();
            long ttime = etime - stime;
            long tpt = ((encrypted.length() * ttime)) / 1024;

            Statement st1 = connection.createStatement();
            st1.executeUpdate("INSERT INTO results VALUES ('" + Pid + "','" + ttime + "','" + tpt + "')");
            st1.close();
        }

        connection.commit();
        connection.close();
        wb.close();
        input.close();

        out.println("<h2>Datasets Uploaded Successfully !!!</h2>");
        out.println("<p align='center'><a href='U_Main.jsp'>Back</a></p>");
    }
} catch (Exception e) {
    out.println("<h3 style='color:red'>Error: " + e.getMessage() + "</h3>");
    e.printStackTrace();
}
%>

          </div>
          <div class="clr"></div>
        </div>
        <p align="right" class="pages"><a href="U_Main.jsp">Back</a></p>
      </div>

      <div class="sidebar">
        <div class="searchform">
          <form id="formsearch" name="formsearch" method="post" action="#">
            <span>
              <input name="editbox_search" class="editbox_search" id="editbox_search" maxlength="80" 
                     value="Search our site:" type="text" />
            </span>
            <input name="button_search" src="images/search.gif" class="button_search" type="image" />
          </form>
        </div>
        <div class="clr"></div>
        <div class="gadget">
          <h2 class="star"><span>Sidebar</span> Menu</h2>
          <div class="clr"></div>
          <ul class="sb_menu">
            <li><a href="U_Main.jsp">Home</a></li>
            <li><a href="U_Login.jsp">Logout</a></li>
          </ul>
        </div>
      </div>
      <div class="clr"></div>
    </div>
  </div>

  <div class="fbg"></div>
  <div class="footer"></div>
</div>
<div align="center"></div>
</body>
</html>
