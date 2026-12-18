import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.ResultSetMetaData;
import java.sql.SQLException;
import java.sql.Statement;

public class CinemaJDBC {

    // Lidhja me bazen e te dhenave
    private static Connection connect() throws SQLException {
        String url = "jdbc:mysql://localhost:3306/cinema_db";
        String user = "root"; // Ndrysho sipas konfigurimit tend
        String password = "@Art1234"; // Ndrysho sipas konfigurimit tend
        return DriverManager.getConnection(url, user, password);
    }

    private static final String[] TITLES = {
            "Q1: Filmat me kohezgjatje mbi 150 minuta",
            "Q2: Filmat me zhanrin perkates",
            "Q3: Sallat me te pakten 3 shfaqje",
            "Q4: Biletat e shitura dhe te ardhurat per film",
            "Q5: Filmat me vleresim mesatar >= 4 nga te pakten 2 kliente",
            "Q6: Klientet me te pakten 2 bileta",
            "Q7: Shitja mujore e biletave sipas zhanrit"
    };

    private static final String[] QUERIES = {
            // Q1
            "SELECT movie_id, title, release_date, duration_min "
                    + "FROM Movie WHERE duration_min > 150 ORDER BY duration_min DESC",

            // Q2
            "SELECT m.title, g.name AS genre, m.release_date "
                    + "FROM Movie m JOIN Genre g ON m.genre_id = g.genre_id "
                    + "ORDER BY g.name, m.title",

            // Q3
            "SELECT h.name AS hall, COUNT(*) AS num_screenings "
                    + "FROM Hall h JOIN Screening s ON s.hall_id = h.hall_id "
                    + "GROUP BY h.hall_id, h.name HAVING COUNT(*) >= 3 "
                    + "ORDER BY num_screenings DESC, h.name",

            // Q4
            "SELECT m.title, COUNT(t.ticket_id) AS tickets_sold, SUM(t.price) AS revenue "
                    + "FROM Ticket t "
                    + "JOIN Screening s ON t.screening_id = s.screening_id "
                    + "JOIN Movie m ON s.movie_id = m.movie_id "
                    + "GROUP BY m.movie_id, m.title HAVING COUNT(t.ticket_id) >= 2 "
                    + "ORDER BY revenue DESC",

            // Q5
            "SELECT m.title, g.name AS genre, COUNT(*) AS num_reviews, AVG(f.rating) AS avg_rating "
                    + "FROM Feedback f "
                    + "JOIN Movie m ON f.movie_id = m.movie_id "
                    + "JOIN Genre g ON m.genre_id = g.genre_id "
                    + "GROUP BY m.movie_id, m.title, g.name "
                    + "HAVING COUNT(*) >= 2 AND AVG(f.rating) >= 4 "
                    + "ORDER BY avg_rating DESC",

            // Q6
            "SELECT c.name, COUNT(DISTINCT i.invoice_id) AS num_invoices, "
                    + "COUNT(t.ticket_id) AS num_tickets, SUM(t.price) AS total_spent "
                    + "FROM Customer c "
                    + "JOIN Invoice i ON i.customer_id = c.customer_id "
                    + "JOIN Ticket t ON t.invoice_id = i.invoice_id "
                    + "GROUP BY c.customer_id, c.name HAVING COUNT(t.ticket_id) >= 2 "
                    + "ORDER BY total_spent DESC",

            // Q7
            "SELECT DATE_FORMAT(i.invoice_date, '%Y-%m') AS month, g.name AS genre, "
                    + "COUNT(t.ticket_id) AS tickets_sold, SUM(t.price) AS revenue "
                    + "FROM Ticket t "
                    + "JOIN Invoice i ON t.invoice_id = i.invoice_id "
                    + "JOIN Screening s ON t.screening_id = s.screening_id "
                    + "JOIN Movie m ON s.movie_id = m.movie_id "
                    + "JOIN Genre g ON m.genre_id = g.genre_id "
                    + "GROUP BY DATE_FORMAT(i.invoice_date, '%Y-%m'), g.name "
                    + "HAVING SUM(t.price) > 5 "
                    + "ORDER BY month, revenue DESC"
    };

    public static void main(String[] args) {
        try (Connection conn = connect()) {
            System.out.println("Lidhja me cinema_db u realizua me sukses.\n");

            // Pyetesoret e pjeses 3
            for (int i = 0; i < QUERIES.length; i++) {
                System.out.println("=== " + TITLES[i] + " ===");
                runQuery(conn, QUERIES[i]);
                System.out.println();
            }
        } catch (SQLException e) {
            System.out.println("SQLException: " + e.getMessage());
        }
    }

    // Ekzekutimi i nje pyetesori
    private static void runQuery(Connection conn, String sql) throws SQLException {
        try (Statement stmt = conn.createStatement(); ResultSet rs = stmt.executeQuery(sql)) {
            printResult(rs);
        }
    }

    // Shfaqja e rezultatit ne forme tabelare
    private static void printResult(ResultSet rs) throws SQLException {
        ResultSetMetaData md = rs.getMetaData();
        int n = md.getColumnCount();

        StringBuilder header = new StringBuilder();
        for (int c = 1; c <= n; c++) {
            header.append(String.format("%-22s", md.getColumnLabel(c)));
        }
        System.out.println(header);
        System.out.println("-".repeat(22 * n));

        int rows = 0;
        while (rs.next()) {
            StringBuilder line = new StringBuilder();
            for (int c = 1; c <= n; c++) {
                line.append(String.format("%-22s", rs.getString(c)));
            }
            System.out.println(line);
            rows++;
        }
        System.out.println("(" + rows + " rreshta)");
    }
}
