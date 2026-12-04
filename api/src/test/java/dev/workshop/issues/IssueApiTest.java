package dev.workshop.issues;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import io.zonky.test.db.AutoConfigureEmbeddedDatabase;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;

// Runs against a real Postgres started by the test (no Docker needed).
@SpringBootTest
@AutoConfigureEmbeddedDatabase(provider = AutoConfigureEmbeddedDatabase.DatabaseProvider.ZONKY)
class IssueApiTest {

    @Autowired
    WebApplicationContext context;

    @Autowired
    IssueRepository issues;

    MockMvc mvc;

    @BeforeEach
    void setUp() {
        issues.deleteAll();
        mvc = MockMvcBuilders.webAppContextSetup(context).build();
    }

    @Test
    void createsAnIssueAndListsIt() throws Exception {
        mvc.perform(post("/api/issues").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"title\":\"  Fix the login page  \"}"))
                .andExpect(status().isCreated())
                .andExpect(header().exists("Location"))
                .andExpect(jsonPath("$.title").value("Fix the login page"))
                .andExpect(jsonPath("$.createdAt").exists());

        mvc.perform(get("/api/issues"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(1))
                .andExpect(jsonPath("$[0].title").value("Fix the login page"));
    }

    @Test
    void rejectsABlankTitle() throws Exception {
        mvc.perform(post("/api/issues").contentType(MediaType.APPLICATION_JSON).content("{\"title\":\"  \"}"))
                .andExpect(status().isBadRequest());
    }

    @Test
    void unknownIssueIsNotFound() throws Exception {
        mvc.perform(get("/api/issues/9999")).andExpect(status().isNotFound());
    }
}
