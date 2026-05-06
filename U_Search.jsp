<%@page import="java.util.Date"%>
<%@page import="java.text.SimpleDateFormat"%>
<%@ page import="java.security.Key" %>
<%@ page import="java.sql.*, javax.crypto.*, javax.crypto.spec.SecretKeySpec" %>
<%@ page import="org.bouncycastle.util.encoders.Base64, org.bouncycastle.util.encoders.Hex" %>
<%@ include file="connect.jsp" %>

<html>
<head><title>Search Dataset</title></head>
<body>
<center>
<h2>Search Dataset</h2>

<form method="get" action="U_Search.jsp">
    <input type="text" name="keyword" placeholder="Enter keyword..." required>
    <input type="submit" value="Search">
</form>
<br>

<table border="1" width="900">
<tr>
    <th>Pid</th>
    <th>Date & Time</th>
    <th>Decrypted Post</th>
    <th>Hash Code</th>
</tr>

<%
long Stime1 = System.currentTimeMillis(); // Start time measurement

String keyword = request.getParameter("keyword");
if (keyword != null && !keyword.trim().isEmpty()) {
    try {
        String sql = "SELECT * FROM datasets";
        PreparedStatement ps = connection.prepareStatement(sql);
        ResultSet rs = ps.executeQuery();

        boolean found = false;
        String secretKey = "ef50a0ef2c3e3a5f";

        while(rs.next()) {
            String pid = rs.getString("Pid");
            String date = rs.getString("Dt");
            String encryptedPost = rs.getString("Post");
            String hashcode = rs.getString("Hc");

            // AES Decryption
            byte[] keyValue = secretKey.getBytes();
            Key key = new SecretKeySpec(keyValue, "AES");
            Cipher c = Cipher.getInstance("AES");
            c.init(Cipher.DECRYPT_MODE, key);

            byte[] decodedValue = Base64.decode(encryptedPost.getBytes());
            byte[] decValue = c.doFinal(decodedValue);
            String decryptedPost = new String(decValue, "UTF-8");

            // Check keyword in decrypted content
            if (decryptedPost.toLowerCase().contains(keyword.toLowerCase())) {
                found = true;
                %>
                <tr>
                    <td><%= pid %></td>
                    <td><%= date %></td>
                    <td><textarea cols="40" rows="6" readonly><%= decryptedPost %></textarea></td>
                    <td><%= hashcode %></td>
                </tr>
                <%
            }
        }

        SimpleDateFormat sdfDate = new SimpleDateFormat("dd/MM/yyyy");
        SimpleDateFormat sdfTime = new SimpleDateFormat("HH:mm:ss");
        Date now = new Date();
        String dt = sdfDate.format(now) + " " + sdfTime.format(now);

        String user = (String)application.getAttribute("uname");
        if (user == null) user = "Guest"; // fallback if no session user

        long endtime1 = System.currentTimeMillis();
        long tt = (endtime1 - Stime1); // total search time in ms

        PreparedStatement psInsert = connection.prepareStatement(
            "INSERT INTO td(qname, uname, dt, td) VALUES (?, ?, ?, ?)"
        );
        psInsert.setString(1, keyword);
        psInsert.setString(2, user);
        psInsert.setString(3, dt);
        psInsert.setLong(4, tt);
        psInsert.executeUpdate();
        psInsert.close();

        if (!found) {
%>
            <tr><td colspan="4" align="center" style="color:red;">No Topics Found For Keyword: <%= keyword %></td></tr>
<%
        }

        rs.close();
        ps.close();

    } catch(Exception e) {
        out.println("<tr><td colspan='4' style='color:red;'>Error: " + e.getMessage() + "</td></tr>");
        e.printStackTrace();
    }

}
%>
</table>
</center>
</body>
</html>
