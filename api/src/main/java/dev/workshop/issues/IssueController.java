package dev.workshop.issues;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.net.URI;
import java.util.List;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/api/issues")
public class IssueController {

    public record NewIssue(@NotBlank @Size(max = 200) String title, @Size(max = 5000) String description) {
    }

    private final IssueRepository issues;

    public IssueController(IssueRepository issues) {
        this.issues = issues;
    }

    @GetMapping
    public List<Issue> list() {
        return issues.findAllByOrderByIdAsc();
    }

    @GetMapping("/{id}")
    public ResponseEntity<Issue> get(@PathVariable Long id) {
        return issues.findById(id).map(ResponseEntity::ok).orElse(ResponseEntity.notFound().build());
    }

    @PostMapping
    public ResponseEntity<Issue> create(@Valid @RequestBody NewIssue body) {
        Issue saved = issues.saveAndFlush(new Issue(body.title().trim(), body.description()));
        Issue reloaded = issues.findById(saved.getId()).orElseThrow();
        return ResponseEntity.created(URI.create("/api/issues/" + saved.getId())).body(reloaded);
    }
}
